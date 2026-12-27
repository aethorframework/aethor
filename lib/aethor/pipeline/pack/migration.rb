# frozen_string_literal: true

require_relative "../../config/host_file"
require_relative "../../support/yaml_writer"
require_relative "loader"
require_relative "local_source"
require_relative "migration/app_rename"
require_relative "migration/defaults"
require_relative "paths"

module Aethor
  module Pipeline
    module Pack
      # What +aethor migrate+ does: it writes aethor's packaged defaults where the files lack what a workspace needs
      # to run ({Defaults}: the sections +workspace.yml+ lacks, line by line so its comments stay; the host's choices
      # +host.yml+ does not make), and renames in each service's checkout the names of an earlier release
      # ({AppRename}). The +local.yml+ of an earlier release is refused, as the loader refuses it: the +aethor
      # migrate+ of 0.10 moves it.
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
        Plan = Data.define(:product_root, :host, :workspace, :notes, :apps) do
          # @return [Boolean] whether there is a default to write or a service to rename
          def needed? = defaults? || !apps.empty?

          # @return [Boolean] whether the pack or the host lacks something aethor's packaged defaults have
          def defaults? = !host.empty? || !workspace.empty?

          # @return [Array<Step>]
          def steps
            [*host_step, *workspace_step] + apps.flat_map(&:steps)
          end

          # Writes the defaults and renames what the services still name as before.
          #
          # @return [void]
          # @raise [Support::YamlWriter::Refused] when a file has no place for a key
          def apply!
            write_defaults!
            apps.each(&:apply!)
          end

          # Writes aethor's packaged defaults where the files lack them, in +workspace.yml+ and +host.yml+.
          #
          # @return [void]
          def write_defaults!
            write_workspace unless workspace.empty?
            host.each { |key, value| Config::HostFile.default.write!(key, value) }
          end

          private

          def workspace_path = Paths.workspace_path(product_root)

          def host_step
            [Step.new(:update, Config::HostFile.default.path, host.keys.join(", "))] unless host.empty?
          end

          def workspace_step
            [Step.new(:update, workspace_path, workspace.keys.join(", "))] unless workspace.empty?
          end

          def write_workspace
            Support::YamlWriter.update(workspace_path) { |writer| with_sections(writer) }
          end

          def with_sections(writer)
            workspace.reduce(writer) { |changed, (section, value)| changed.set([section], value) }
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
        # @raise [ValidationError] when the pack still has a retired entry (+local.yml+)
        def plan(product_root)
          Loader.refuse_retired_files(product_root)
          defaults = Defaults.new(product_root:)
          Plan.new(
            product_root:,
            host: Defaults.host,
            workspace: defaults.workspace_sections,
            notes: defaults.notes,
            apps: renames(product_root),
          )
        end
      end
    end
  end
end
