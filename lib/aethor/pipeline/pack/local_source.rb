# frozen_string_literal: true

require "json"
require "yaml"

require_relative "../../adapters/registry"
require_relative "../../extensions"
require_relative "../../config/host_file"
require_relative "errors"
require_relative "machine_skip"
require_relative "paths"
require_relative "profile_selection"
require_relative "schema"
require_relative "variants"

module Aethor
  module Pipeline
    module Pack
      # Where the local configuration of a workspace comes from: the raw document of +kind: Configuration+ every
      # reader of the pack takes (its runtime, host, network, policy, services and profiles).
      #
      # The document is built from +workspace.yml+ (the contract) and from the host's file ({Config::HostFile}): the
      # workspace says its domain, its policy and what each capability runs (+module+, +version+, +resources+); the
      # host says its runtime, runtime manager, ingress, DNS and TLS ({HOST_KEYS}), and its static hosting. Nothing
      # comes from aethor's packaged defaults: a +workspace.yml+ without +capabilities+ is refused
      # (+capabilities: {}+ runs none), and so is a +host.yml+ that leaves one of {HOST_KEYS} out; +aethor init+ and
      # +aethor migrate+ write the defaults into the files. Each variant in +profiles/+ ({Variants}) is a profile
      # resolved over the capabilities; the one this machine selected also sets the domain and the policy, and the
      # services it turns off are skipped with those of +.aethor/state/skip+ ({MachineSkip}). The +local.yml+ of an
      # earlier release is not read: the pack's loader refuses it ({Schema::RETIRED_ENTRIES}).
      module LocalSource
        # What a capability of the contract carries besides what the profile binds.
        CONTRACT_KEYS = %w[contract resources].freeze
        # What +aethor migrate+ writes from the packaged example into a +workspace.yml+ that lacks it.
        EXAMPLE_KEYS = %w[network policy capabilities].freeze
        # The host's choices +host.yml+ must make (its static hosting is the kind's default when it names none).
        HOST_KEYS = %w[runtime runtime_manager ingress dns tls].freeze

        # The document built from the contract, the host's choices and the variants (+active+ is the selected one,
        # or nil), with the services this machine skips.
        Synthesis = Data.define(:workspace, :host, :variants, :active, :skipped) do
          # @return [Hash] string keys
          def raw
            {
              "apiVersion" => Schema::API_VERSION,
              "kind" => Schema::CONFIGURATION_KIND,
              "metadata" => { "name" => Schema::LOCAL_CONFIGURATION },
              "runtime" => { "implementation" => host.fetch("runtime") },
              "host" => host_section,
              "network" => network,
              "policy" => policy,
              "services" => services,
              "profiles" => profiles,
            }.compact
          end

          private

          def profiles
            base = workspace.fetch("capabilities")
            own = variants.to_h { |variant| [variant.name, profile(Variants.resolve(base, variant.capabilities))] }
            own.merge(Schema::DEFAULT_PROFILE_NAME => profile(base))
          end

          # @return [Hash] each capability as it runs, then the host's ingress and TLS modules; the kinds extensions
          #   add bind no module ({Extensions::Capabilities} gives them to the extension)
          def profile(capabilities)
            capabilities
              .reject { |kind, _entry| Extensions.capability_kind(kind) }
              .transform_values { |entry| LocalSource.binding(entry) }
              .merge(platform)
          end

          def policy
            base = workspace["policy"]
            change = active&.policy
            change ? Variants.resolve(Hash(base), change) : base
          end

          def services
            skip = skipped | Array(active&.services_off)
            { "skip" => skip } unless skip.empty?
          end

          def ingress
            choice = host["ingress"]
            choice.is_a?(String) ? { "adapter" => choice } : Hash(choice)
          end

          def platform
            tls = host["tls"]
            adapter = ingress["adapter"]
            entry = adapter && {
              "module" => LocalSource.module_of(:ingress, adapter),
              "version" => ingress["version"],
            }

            {
              "ingress" => entry&.compact,
              "tls" => tls && { "module" => LocalSource.module_of(:tls, tls) },
            }.compact
          end

          def network
            {
              "domain" => active&.domain || workspace.dig("network", "domain"),
              "ingress" => ingress["adapter"],
              "dns" => host["dns"],
              "static_hosting" => host["static_hosting"],
            }.compact
          end

          def host_section
            { "runtime_manager" => host.fetch("runtime_manager") }
          end
        end

        module_function

        # @param product_root [String]
        # @return [Hash] the raw document, with symbol keys as the configuration contract reads it
        # @raise [ValidationError] when +workspace.yml+ says no capabilities, or +host.yml+ leaves one of
        #   {HOST_KEYS} out
        def raw(product_root)
          workspace = contract_workspace(product_root)
          raise ValidationError, [no_capabilities(product_root)] unless workspace

          symbolized(synthesis(product_root, workspace).raw)
        end

        # @param product_root [String]
        # @return [String] the refusal of a +workspace.yml+ that says no capabilities
        def no_capabilities(product_root)
          I18n.t("pipeline.pack.errors.no_capabilities", path: Paths.workspace_path(product_root))
        end

        # @param product_root [String]
        # @return [Boolean] whether +workspace.yml+ declares its capabilities, so the document can be built
        def from_contract?(product_root)
          contract_workspace(product_root).is_a?(Hash)
        end

        # @param product_root [String]
        # @return [Hash, nil] +workspace.yml+ (string keys) when it declares its capabilities; nil otherwise
        def contract_workspace(product_root)
          own = workspace_raw(product_root)
          own if contract?(own)
        end

        # @param product_root [String]
        # @return [Hash] +capabilities+ of +workspace.yml+ with the variant this machine selected applied (string
        #   keys); empty when it declares none
        def active_capabilities(product_root)
          base = contract_workspace(product_root)&.fetch("capabilities") || {}
          variant = Variants.find(product_root, ProfileSelection.read(product_root))
          variant ? Variants.resolve(base, variant.capabilities) : base
        end

        # @param kind [Symbol, String]
        # @param product_root [String]
        # @return [String, nil] the engine the workspace's contract names for +kind+
        def contract_engine(kind, product_root)
          contract_workspace(product_root)&.dig("capabilities", kind.to_s, "contract", "engine")
        end

        # @return [Hash] the host's choices, as its file makes them
        # @raise [ValidationError] when the file leaves one of {HOST_KEYS} out
        def host_choices
          file = Config::HostFile.default
          choices = file.read
          missing = HOST_KEYS - choices.keys
          return choices if missing.empty?

          raise ValidationError, [
            I18n.t("pipeline.pack.errors.host_choices", path: file.path, keys: missing.join(", ")),
          ]
        end

        # @param entry [Hash, Object] a capability of the contract, or a kind with facets (+observability+); what a
        #   variant says of a capability the workspace lacks is left as it is, for the profile's check to name
        # @return [Hash, Object] the profile's binding: +module+, +version+ and the resources
        def binding(entry)
          return entry unless entry.is_a?(Hash)
          return entry.transform_values { |facet| binding(facet) } unless entry.key?("module")

          entry.except(*CONTRACT_KEYS).merge(entry.fetch("resources", {}))
        end

        # @param kind [Symbol]
        # @param id [Object] an adapter id
        # @return [String] the catalog module of that adapter
        def module_of(kind, id)
          name = id.to_s
          Adapters::Registry.find(kind, name)&.module_name || name
        end

        # @param kind [Symbol]
        # @return [String]
        def default_id(kind)
          Adapters::Registry.ids(kind).first
        end

        # @param product_root [String]
        # @return [Hash, nil] +workspace.yml+ as it is, with string keys; nil when it is missing or unreadable
        def workspace_raw(product_root)
          path = Paths.workspace_path(product_root)
          File.file?(path) ? YAML.safe_load_file(path) : nil
        rescue Psych::Exception
          nil
        end

        def synthesis(product_root, workspace)
          variants = Variants.read(product_root)
          Synthesis.new(
            workspace:,
            host: host_choices,
            variants:,
            active: variants.find { |variant| variant.name == ProfileSelection.read(product_root) },
            skipped: MachineSkip.read(product_root),
          )
        end

        def contract?(workspace)
          workspace.is_a?(Hash) && workspace["capabilities"].is_a?(Hash)
        end

        def symbolized(raw)
          JSON.parse(JSON.generate(raw), symbolize_names: true)
        end

        private_class_method :synthesis, :contract?, :symbolized
      end
    end
  end
end
