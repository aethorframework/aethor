# frozen_string_literal: true

require_relative "../../../extensions"
require_relative "../../capability_registry"

module Aethor
  module Pipeline
    module Pack
      module Workspace
        # The +capabilities+ of +workspace.yml+: what each capability of the workspace is (its +contract+: the
        # +engine+, the major +version+ and, where the kind has them, +extensions+) and what the default profile
        # runs for it (+module+, +version+, +resources+ with +memory+ and +cpu+). A kind with facets
        # (+observability+) holds one such entry per facet. A version outside the contract's major is refused. A kind
        # an extension adds is checked by its contract ({Extensions::CapabilityKind}); a kind neither aethor nor an
        # installed extension has is refused.
        module CapabilitiesSchema
          ENTRY_KEYS = %w[contract module version resources].freeze
          CONTRACT_KEYS = %w[engine version extensions].freeze
          RESOURCE_KEYS = %w[memory cpu].freeze

          # One capability, or one facet of a kind, with the path that names it in messages.
          Entry = Data.define(:label, :value) do
            # @return [Array<String>]
            def errors
              return ["#{label} must be a mapping"] unless value.is_a?(Hash)
              return own_errors if value.key?("module")

              value.flat_map { |facet, entry| Entry.new(label: "#{label}.#{facet}", value: entry).errors }
            end

            private

            def own_errors
              [
                *CapabilitiesSchema.unknown(label, value, ENTRY_KEYS),
                *("#{label}.module must be a string" unless value["module"].is_a?(String)),
                *contract_errors,
                *CapabilitiesSchema.unknown("#{label}.resources", Hash(value["resources"]), RESOURCE_KEYS),
              ]
            end

            def contract_errors
              contract = value.fetch("contract", {})
              return ["#{label}.contract must be a mapping"] unless contract.is_a?(Hash)

              [*CapabilitiesSchema.unknown("#{label}.contract", contract, CONTRACT_KEYS), *major_errors(contract)]
            end

            # The version when its major is not the contract's.
            def major_errors(contract)
              major = contract["version"].to_s
              version = value["version"].to_s
              return [] if version.empty? || major.empty? || version.split(".").first == major

              ["#{label}.version #{version} is outside the contract's major #{major}"]
            end
          end

          module_function

          # @param capabilities [Object] +capabilities+ of +workspace.yml+ (string keys)
          # @return [Array<String>]
          def errors(capabilities)
            return ["capabilities must be a mapping"] unless capabilities.is_a?(Hash)

            capabilities.flat_map { |kind, entry| kind_errors(kind, entry) }
          end

          # @param kind [String]
          # @param entry [Object]
          # @return [Array<String>]
          def kind_errors(kind, entry)
            added = Extensions.capability_kind(kind)
            return added.errors(entry) if added
            unless known?(kind)
              return ["capabilities.#{kind} is not a capability of aethor or of an installed extension"]
            end

            Entry.new(label: "capabilities.#{kind}", value: entry).errors
          end

          # @param kind [String]
          # @return [Boolean]
          def known?(kind)
            CapabilityRegistry::CAPABILITIES.include?(kind.to_sym)
          end

          # @param label [String]
          # @param hash [Hash]
          # @param allowed [Array<String>]
          # @return [Array<String>]
          def unknown(label, hash, allowed)
            (hash.keys.map(&:to_s) - allowed).map { |key| "#{label}.#{key} is not a key of #{label}" }
          end
        end
      end
    end
  end
end
