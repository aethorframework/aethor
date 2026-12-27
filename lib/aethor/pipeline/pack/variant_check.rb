# frozen_string_literal: true

require "yaml"

require_relative "../../workspace/apps/service_manifest"
require_relative "local_source"
require_relative "profile_selection"
require_relative "schema"
require_relative "variants"
require_relative "workspace/capabilities_schema"

module Aethor
  module Pipeline
    module Pack
      # What the variants of a pack get wrong ({Variants}): each file's envelope and sections, the contract
      # checked on the capabilities the variant resolves to, and, for the variant a machine selects, a capability
      # it turns off while a service it keeps relies on it. Each message starts with the file it is about.
      module VariantCheck
        KEYS = %w[apiVersion kind metadata capabilities services network policy].freeze
        NETWORK_KEYS = %w[domain].freeze
        NO_CONTRACT = "resolves over the capabilities of workspace.yml; run aethor migrate to move local.yml there"
        POLICY_VALUES = {
          "lifecycle" => Schema::LIFECYCLES,
          "destroy" => Schema::DESTROY_EXPECTATIONS,
          "domain_pattern" => nil,
        }.freeze

        # The envelope and the sections of one variant, against the workspace it resolves over.
        FileCheck = Data.define(:variant, :workspace) do
          # @return [Array<String>] without the file's name
          def errors
            [*envelope_errors, *capability_errors, *service_errors, *network_errors, *policy_errors]
          end

          private

          def raw = variant.raw

          def name = variant.name

          def envelope_errors
            [
              *("apiVersion must be #{Schema::API_VERSION}" unless raw["apiVersion"] == Schema::API_VERSION),
              *("kind must be #{Schema::PROFILE_KIND}" unless raw["kind"] == Schema::PROFILE_KIND),
              *("metadata.name must be #{name}, the file's name" unless raw.dig("metadata", "name") == name),
              *name_errors,
              *VariantCheck.unknown(nil, raw, KEYS),
            ]
          end

          def name_errors
            if name == Schema::DEFAULT_PROFILE_NAME
              ["#{name} is the profile of workspace.yml itself; give the variant another name"]
            elsif !Schema::CONFIGURATION_NAME_PATTERN.match?(name)
              ["#{name} is not a profile name (#{Schema::CONFIGURATION_NAME_PATTERN.source})"]
            else
              []
            end
          end

          def capability_errors
            change = raw.fetch("capabilities", {})
            return ["capabilities must be a mapping"] unless change.is_a?(Hash)

            Workspace::CapabilitiesSchema.errors(Variants.resolve(workspace.fetch("capabilities"), change))
          end

          def service_errors
            Sections.services(raw.fetch("services", {}), Hash(workspace["services"]).keys.map(&:to_s))
          end

          def network_errors
            Sections.network(raw.fetch("network", {}))
          end

          def policy_errors
            Sections.policy(raw.fetch("policy", {}))
          end
        end

        # The sections of a variant besides its capabilities, each checked on its own.
        module Sections
          module_function

          # @param services [Object]
          # @param known [Array<String>] the services of +workspace.yml+
          # @return [Array<String>]
          def services(services, known)
            return ["services must be a mapping"] unless services.is_a?(Hash)

            services.flat_map do |service, value|
              label = "services.#{service}"
              [
                *("#{label} is not a service of workspace.yml" unless known.include?(service.to_s)),
                *("#{label} may only be false, which turns the service off" unless value == false),
              ]
            end
          end

          # @param network [Object]
          # @return [Array<String>]
          def network(network)
            return ["network must be a mapping"] unless network.is_a?(Hash)

            [
              *VariantCheck.unknown("network", network, NETWORK_KEYS),
              *("network.domain must be a string" unless network.fetch("domain", "").is_a?(String)),
            ]
          end

          # @param policy [Object]
          # @return [Array<String>]
          def policy(policy)
            return ["policy must be a mapping"] unless policy.is_a?(Hash)

            VariantCheck.unknown("policy", policy, POLICY_VALUES.keys) +
              policy.filter_map { |key, value| value_error("policy.#{key}", value, POLICY_VALUES[key]) }
          end

          # @param label [String]
          # @param value [Object]
          # @param allowed [Array<String>, nil] nil when any value is
          # @return [String, nil]
          def value_error(label, value, allowed)
            "#{label} must be one of #{allowed.join(', ')}" if allowed && !allowed.include?(value)
          end
        end

        # A variant that turns off a capability a service it keeps relies on: the workspace's database
        # (+spec.database+ of the service's +aethor.yml+) or a module it +requires+. Only the checkouts present
        # with a valid +aethor.yml+ say what they rely on.
        Reliance = Data.define(:variant, :workspace, :product_root) do
          # @return [Array<String>] without the file's name
          def errors
            kept.flat_map { |service| service_errors(service) }
          end

          private

          def base
            workspace.fetch("capabilities")
          end

          def resolved
            Variants.resolve(base, variant.capabilities)
          end

          def kept
            skipped = Array(LocalSource.own_local(product_root).dig("services", "skip")).map(&:to_s)
            Hash(workspace["services"]).keys.map(&:to_s) - skipped - variant.services_off
          end

          def service_errors(service)
            manifest = Aethor::Workspace::Apps::ServiceManifest.read(File.join(product_root, service))
            return [] unless manifest.present && manifest.valid?

            settings = manifest.settings
            [*database_error(service, settings), *settings.requires.filter_map { |name| module_error(service, name) }]
          end

          def database_error(service, settings)
            kind = "database"
            return unless settings.database? && base.key?(kind) && !resolved.key?(kind)

            "turns off capabilities.#{kind}, which #{service} relies on (spec.database of its aethor.yml)"
          end

          def module_error(service, name)
            return unless VariantCheck.modules(base).include?(name) && !VariantCheck.modules(resolved).include?(name)

            "turns off #{name}, which #{service} requires (spec.requires of its aethor.yml)"
          end
        end

        module_function

        # @param product_root [String]
        # @return [Array<String>] the errors of every variant file, and the reliance of the selected one
        def errors(product_root)
          files = Variants.files(product_root)
          return [] if files.empty?
          return ["#{Schema::PROFILES_DIR_NAME}/ #{NO_CONTRACT}"] unless LocalSource.from_contract?(product_root)

          files_errors(product_root, files) + reliance_errors(product_root, ProfileSelection.read(product_root))
        end

        # The contract checked on what a file of an extension's configuration kind changes in the capabilities,
        # for a kind whose files are variants too (a remote environment).
        #
        # @param product_root [String]
        # @param change [Hash] what the file says under +capabilities+ (string keys)
        # @return [Array<String>]
        def capability_errors(product_root, change)
          return [NO_CONTRACT] unless LocalSource.from_contract?(product_root)

          base = LocalSource.contract_workspace(product_root).fetch("capabilities")
          Workspace::CapabilitiesSchema.errors(Variants.resolve(base, change))
        end

        # @param product_root [String]
        # @param name [String, nil] a profile name
        # @return [Array<String>] the capabilities the variant +name+ turns off while a service it keeps relies on
        #   them; none when +name+ is not a variant
        def reliance_errors(product_root, name)
          variant = Variants.find(product_root, name)
          return [] unless variant && LocalSource.from_contract?(product_root)

          reliance = Reliance.new(variant:, workspace: LocalSource.contract_workspace(product_root), product_root:)
          labelled(variant, reliance.errors)
        end

        # @param capabilities [Hash] string keys
        # @return [Array<String>] the modules the capabilities run, facets included
        def modules(capabilities)
          capabilities.values.grep(Hash).flat_map do |entry|
            entry.key?("module") ? [entry["module"]] : modules(entry)
          end
        end

        # @param label [String, nil] the section, nil for the top level
        # @param hash [Hash]
        # @param allowed [Array<String>]
        # @return [Array<String>]
        def unknown(label, hash, allowed)
          (hash.keys.map(&:to_s) - allowed).map do |key|
            label ? "#{label}.#{key} is not a key of #{label}" : "#{key} is not a key of a profile"
          end
        end

        def files_errors(product_root, files)
          workspace = LocalSource.contract_workspace(product_root)
          files.flat_map { |path| file_errors(path, workspace) }
        end

        def file_errors(path, workspace)
          variant = Variants::Variant.new(name: path.basename(".yml").to_s, raw: YAML.safe_load_file(path))
          labelled(variant, variant_errors(variant, workspace))
        rescue Psych::Exception => error
          ["#{Schema::PROFILES_DIR_NAME}/#{path.basename}: #{error.message}"]
        end

        def variant_errors(variant, workspace)
          variant.raw.is_a?(Hash) ? FileCheck.new(variant:, workspace:).errors : ["must be a mapping"]
        end

        def labelled(variant, messages)
          messages.map { |message| "#{variant.label}: #{message}" }
        end

        private_class_method :files_errors, :file_errors, :variant_errors, :labelled
      end
    end
  end
end
