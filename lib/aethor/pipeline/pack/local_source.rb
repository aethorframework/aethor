# frozen_string_literal: true

require "json"
require "yaml"

require_relative "../../adapters/registry"
require_relative "../../config/host_file"
require_relative "../../support/validation/yaml_loader"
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
      # host says its runtime, runtime manager, ingress, DNS, TLS and static hosting, each taken from the packaged
      # defaults when it does not say. Each variant in +profiles/+ ({Variants}) is a profile resolved over the
      # capabilities; the one this machine selected also sets the domain and the policy, and the services it turns
      # off are skipped with those of +.aethor/state/skip+ ({MachineSkip}). A +workspace.yml+ without
      # +capabilities+ takes the packaged example's.
      #
      # A pack of an earlier release still has +local.yml+ until +aethor migrate+ moves it: its profiles and
      # skipped services are kept beside the contract (a variant wins over a profile of the same name), and without
      # +capabilities+ in +workspace.yml+ it is the document, as before.
      module LocalSource
        # What a capability of the contract carries besides what the profile binds.
        CONTRACT_KEYS = %w[contract resources].freeze
        # What a +workspace.yml+ without capabilities takes from the packaged example.
        EXAMPLE_KEYS = %w[network policy capabilities].freeze

        # The document built from the contract, the host's choices, the variants (+active+ is the selected one,
        # or nil) and what +local.yml+ still holds.
        Synthesis = Data.define(:workspace, :host, :legacy, :variants, :active, :skipped) do
          # @return [Hash] string keys
          def raw
            {
              "apiVersion" => Schema::API_VERSION,
              "kind" => Schema::CONFIGURATION_KIND,
              "metadata" => { "name" => Schema::LOCAL_CONFIGURATION },
              "runtime" => { "implementation" => host.fetch("runtime") { LocalSource.default_id(:runtime) } },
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
            legacy.fetch("profiles", {}).merge(own, Schema::DEFAULT_PROFILE_NAME => profile(base))
          end

          # @return [Hash] each capability as it runs, then the host's ingress and TLS modules
          def profile(capabilities)
            capabilities.transform_values { |entry| LocalSource.binding(entry) }.merge(platform)
          end

          def policy
            base = workspace["policy"]
            change = active&.policy
            change ? Variants.resolve(Hash(base), change) : base
          end

          def services
            old = legacy["services"]
            listed = Hash(old).fetch("skip", [])
            listed.is_a?(Array) ? with_skip(old, listed) : old # the contract names what is wrong
          end

          def with_skip(old, listed)
            skip = listed | skipped | Array(active&.services_off)
            skip.empty? ? old : Hash(old).merge("skip" => skip)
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
            old = legacy.fetch("network", {})
            {
              "domain" => active&.domain || workspace.dig("network", "domain") || old["domain"],
              "ingress" => ingress["adapter"] || old["ingress"] || LocalSource.default_id(:ingress),
              "dns" => host["dns"] || old["dns"],
              "static_hosting" => host["static_hosting"] || old["static_hosting"],
            }.compact
          end

          def host_section
            section = legacy.fetch("host", {}).merge("runtime_manager" => host["runtime_manager"]).compact
            section unless section.empty?
          end
        end

        module_function

        # @param product_root [String]
        # @return [Hash] the raw document, with symbol keys as the configuration contract reads it
        # @raise [Errno::ENOENT] when +local.yml+ is needed and missing
        def raw(product_root)
          workspace = contract_workspace(product_root)
          return Support::Validation::YamlLoader.read(Paths.local_configuration_path(product_root)) unless workspace

          symbolized(synthesis(product_root, workspace).raw)
        end

        # @param product_root [String]
        # @return [Boolean] whether the document comes from the contract: always, but for a pack of an earlier
        #   release whose +local.yml+ is the document
        def from_contract?(product_root)
          contract_workspace(product_root).is_a?(Hash)
        end

        # @param product_root [String]
        # @return [Hash, nil] +workspace.yml+ (string keys) with its contract, the packaged example's when it
        #   declares none; nil when +local.yml+ is the document
        def contract_workspace(product_root)
          own = workspace_raw(product_root)
          return own if contract?(own)
          return if File.file?(Paths.local_configuration_path(product_root))

          example = YAML.safe_load_file(File.join(Paths.example_root, Schema::WORKSPACE_FILE))
          example.slice(*EXAMPLE_KEYS).merge(Hash(own).except("capabilities"))
        end

        # @param kind [Symbol, String]
        # @param product_root [String]
        # @return [String, nil] the engine the workspace's contract names for +kind+
        def contract_engine(kind, product_root)
          contract_workspace(product_root)&.dig("capabilities", kind.to_s, "contract", "engine")
        end

        # @return [Hash] the host's choices: those of its file, then the packaged defaults
        def host_choices
          Config::HostFile.new(path: Paths.example_host_path).read.merge(Config::HostFile.default.read)
        end

        # @param entry [Hash] a capability of the contract, or a kind with facets (+observability+)
        # @return [Hash] the profile's binding: +module+, +version+ and the resources
        def binding(entry)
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

        # @param product_root [String]
        # @return [Hash] the pack's +local.yml+ (string keys); empty when there is none
        def own_local(product_root)
          path = Paths.local_configuration_path(product_root)
          legacy = File.file?(path) ? YAML.safe_load_file(path) : {}
          legacy.is_a?(Hash) ? legacy : {}
        end

        def synthesis(product_root, workspace)
          variants = Variants.read(product_root)
          Synthesis.new(
            workspace:,
            host: host_choices,
            legacy: own_local(product_root),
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
