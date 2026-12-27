# frozen_string_literal: true

require "fileutils"
require "yaml"

require_relative "../../adapters/registry"
require_relative "../../config/host_file"
require_relative "../../support/yaml_writer"
require_relative "local_source"
require_relative "machine_skip"
require_relative "migration/app_rename"
require_relative "migration/defaults"
require_relative "migration/legacy_profile"
require_relative "paths"
require_relative "schema"
require_relative "variants"

module Aethor
  module Pipeline
    module Pack
      # What +aethor migrate+ does with the +local.yml+ of an earlier release: the host's choices go to
      # +host.yml+ (those it does not make yet), +network.domain+, +policy+ and the default profile go to
      # +workspace.yml+ (the sections it lacks, written line by line so its comments stay), each other profile
      # becomes a variant in +profiles/+, +services.skip+ goes to +.aethor/state/skip+, and +local.yml+ is
      # removed. The tools of +host.tools+ are no longer installed; the plan names them. In each service's checkout,
      # the names of an earlier release are renamed ({AppRename}). What aethor runs from its packaged defaults
      # because neither the pack nor +host.yml+ says it is written too ({Defaults}), so the files say what runs.
      module Migration
        # One change of the plan, as the command shows it: +action+ (+:create+, +:update+, +:remove+), the file
        # and what changes in it.
        Step = Data.define(:action, :file, :detail) do
          # @return [String] the file, and what changes in it when the step says
          def label
            detail ? "#{file} (#{detail})" : file
          end
        end

        # What the migration of one pack writes.
        Plan = Data.define(:product_root, :host, :workspace, :profiles, :skip, :notes, :apps) do
          # @return [Boolean] whether there is a +local.yml+ to migrate, a default to write or a service to rename
          def needed? = local? || defaults? || !apps.empty?

          # @return [Boolean] whether the pack or the host leaves something to aethor's packaged defaults
          def defaults? = !local? && (!host.empty? || !workspace.empty?)

          # @return [Array<Step>]
          def steps
            (local? ? local_steps : [*host_step, *workspace_step]) + apps.flat_map(&:steps)
          end

          # Writes every change, removes +local.yml+ and renames what the services still name as before.
          #
          # @return [void]
          # @raise [Support::YamlWriter::Refused] when a file has no place for a key
          def apply!
            local? ? apply_local! : write_defaults!
            apps.each(&:apply!)
          end

          # Writes what aethor runs from its packaged defaults, in +workspace.yml+ and +host.yml+.
          #
          # @return [void]
          def write_defaults!
            write_workspace unless workspace.empty?
            write_host
          end

          private

          def local? = File.file?(local_path)

          def local_steps
            return [] unless local?

            [*host_step, *workspace_step, *profile_steps, *skip_step, Step.new(:remove, local_path, nil)]
          end

          def apply_local!
            write_workspace
            write_host
            write_machine
            File.delete(local_path)
          end

          def write_host
            host.each { |key, value| Config::HostFile.default.write!(key, value) }
          end

          # The variants, and the services this machine leaves out.
          def write_machine
            profiles.each { |name, document| write_profile(name, document) }
            MachineSkip.add(product_root, skip) unless skip.empty?
          end

          def local_path = Paths.local_configuration_path(product_root)

          def workspace_path = Paths.workspace_path(product_root)

          def profile_path(name)
            File.join(Paths.profiles_dir(product_root), "#{name}.yml")
          end

          def host_step
            [Step.new(:update, Config::HostFile.default.path, host.keys.join(", "))] unless host.empty?
          end

          def workspace_step
            [Step.new(:update, workspace_path, workspace.keys.join(", "))] unless workspace.empty?
          end

          def profile_steps
            profiles.keys.map { |name| Step.new(:create, profile_path(name), nil) }
          end

          def skip_step
            [Step.new(:update, Paths.skip_path(product_root), skip.join(", "))] unless skip.empty?
          end

          def write_workspace
            Support::YamlWriter.update(workspace_path) { |writer| with_sections(writer) }
          end

          def with_sections(writer)
            workspace.reduce(writer) { |changed, (section, value)| changed.set([section], value) }
          end

          def write_profile(name, document)
            path = profile_path(name)
            FileUtils.mkdir_p(File.dirname(path))
            File.write(path, YAML.dump(document).delete_prefix("---\n"))
          end
        end

        # Reads the pack's +local.yml+ and what the host and the workspace already say.
        Source = Data.define(:legacy, :workspace, :host) do
          # @return [Hash] the host's choices +local.yml+ makes and +host.yml+ does not
          def host_choices
            network = legacy.fetch("network", {})
            {
              "runtime" => legacy.dig("runtime", "implementation"),
              "runtime_manager" => legacy.dig("host", "runtime_manager"),
              "ingress" => ingress(network["ingress"]),
              "dns" => network["dns"],
              "tls" => tls,
              "static_hosting" => network["static_hosting"],
            }.compact.reject { |key, _value| host.key?(key) }
          end

          # @return [Hash] the sections +workspace.yml+ lacks
          def workspace_sections
            {
              "network" => (domain if legacy.dig("network", "domain") && !workspace.dig("network", "domain")),
              "policy" => (legacy["policy"] unless workspace["policy"]),
              "capabilities" => (default.contract_capabilities unless workspace["capabilities"]),
            }.compact
          end

          # @return [Hash{String => Hash}] a variant document for each other profile, by name
          def variants(existing)
            base = base_capabilities
            others.reject { |name, _body| existing.include?(name) }.to_h do |name, body|
              change = Variants.difference(base, LegacyProfile.new(body:).capabilities)
              [name, Source.variant_document(name, change)]
            end
          end

          # @return [Array<String>]
          def skip = Array(legacy.dig("services", "skip")).map(&:to_s)

          # @return [Array<String>] what the plan says besides its steps
          def notes
            tools = Hash(legacy.dig("host", "tools")).values.flatten.filter_map { |tool| Hash(tool)["name"] }
            [*("host.tools (#{tools.uniq.join(', ')}) are no longer installed" unless tools.empty?), *dropped]
          end

          class << self
            # @param name [String] a profile
            # @param body [Hash]
            # @return [Array<String>] a note for each key of its bindings the contract has no place for
            def dropped_notes(name, body)
              LegacyProfile.new(body:).dropped.map { |key| "profiles.#{name}.#{key} has no place in the contract" }
            end

            # @param name [String]
            # @param capabilities [Hash]
            # @return [Hash]
            def variant_document(name, capabilities)
              {
                "apiVersion" => Schema::API_VERSION,
                "kind" => Schema::PROFILE_KIND,
                "metadata" => { "name" => name },
                "capabilities" => capabilities,
              }
            end
          end

          private

          def profiles = Hash(legacy["profiles"])

          def default = LegacyProfile.new(body: Hash(profiles[Schema::DEFAULT_PROFILE_NAME]))

          def others = profiles.except(Schema::DEFAULT_PROFILE_NAME)

          def domain = { "domain" => legacy.dig("network", "domain") }

          def base_capabilities
            own = workspace["capabilities"]
            return default.capabilities unless own

            own.transform_values { |entry| entry.except("contract") }
          end

          def ingress(adapter)
            version = default.body.dig("ingress", "version")
            return adapter unless adapter && version

            { "adapter" => adapter, "version" => version }
          end

          def tls
            name = default.body.dig("tls", "module")
            return unless name

            Adapters::Registry.ids(:tls).find { |id| Adapters::Registry.find(:tls, id).module_name == name } || name
          end

          def dropped
            profiles.flat_map { |name, body| Source.dropped_notes(name, body) }
          end
        end

        module_function

        # @param product_root [String]
        # @return [Array<AppRename>] the services of +workspace.yml+ whose checkout has names to rename
        def renames(product_root)
          services = Hash(LocalSource.workspace_raw(product_root)&.fetch("services", nil)).keys
          renames = services.map { |name| AppRename.new(path: File.join(product_root, name.to_s)) }
          renames.reject { |app| app.steps.empty? }
        end

        # @param product_root [String]
        # @return [Plan]
        def plan(product_root)
          source = Source.new(
            legacy: LocalSource.own_local(product_root),
            workspace: Hash(LocalSource.workspace_raw(product_root)),
            host: Config::HostFile.default.read,
          )
          existing = Variants.read(product_root).map(&:name)
          defaults = Defaults.new(product_root:)
          Plan.new(
            apps: renames(product_root),
            product_root:,
            host: host_choices(source),
            workspace: source.workspace_sections.merge(defaults.workspace_sections),
            profiles: source.variants(existing),
            skip: source.skip,
            notes: source.notes + defaults.notes,
          )
        end

        # @return [Hash] the host's choices of +local.yml+, then the packaged ones neither it nor +host.yml+ makes
        def host_choices(source)
          choices = source.host_choices
          choices.merge(Defaults.host(choices))
        end
      end
    end
  end
end
