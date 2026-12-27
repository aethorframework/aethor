# frozen_string_literal: true

require_relative "../../../adapters/hooks"
require_relative "../../../adapters/registry"

module Aethor
  module Pipeline
    module Pack
      module Migration
        PLATFORM = %w[ingress tls].freeze
        RESOURCES = %w[memory cpu].freeze
        KEPT = (%w[module version] + RESOURCES).freeze

        # A profile of the +local.yml+ of an earlier release, read as capabilities of the contract: each binding
        # (+module+, +version+, +memory+, +cpu+) becomes an entry (+module+, +version+, +resources+), and a kind
        # with facets (+observability+) one entry per facet. The ingress and the TLS are the host's, so they are
        # left out.
        LegacyProfile = Data.define(:body) do
          class << self
            # @param binding [Hash] a kind's binding, or its facets
            # @return [Hash] its entry, or an entry per facet
            def shaped(binding)
              return entry(binding) if binding.key?("module")

              binding.transform_values { |facet| entry(facet) }
            end

            # @param binding [Hash] one binding of a profile
            # @return [Hash] its entry in the contract
            def entry(binding)
              resources = binding.slice(*RESOURCES)
              {
                "module" => binding["module"],
                "version" => binding["version"],
                "resources" => (resources unless resources.empty?),
              }.compact
            end

            # @param entry [Hash] an entry, or a kind's facets
            # @return [Hash] the entry with its contract first; facets stay as they are
            def with_contract(entry)
              name = entry["module"]
              name ? { "contract" => contract(name, entry["version"]) }.merge(entry) : entry
            end

            # @param name [String] a catalog module
            # @param version [String, nil]
            # @return [Hash] the engine (the adapter's +contract_engine+, else the module) and the major version
            def contract(name, version)
              engine = Adapters::Hooks.call(Adapters::Registry.service(name), :contract_engine) || name
              { "engine" => engine, "version" => version&.split(".")&.first }.compact
            end

            # @param label [String] the binding's kind, or +kind.facet+
            # @param binding [Hash]
            # @return [Array<String>] its keys the contract has no place for, as +label.key+
            def dropped_keys(label, binding)
              return (binding.keys - KEPT).map { |key| "#{label}.#{key}" } if binding.key?("module")

              binding.flat_map { |facet, inner| dropped_keys("#{label}.#{facet}", Hash(inner)) }
            end
          end

          # @return [Hash] the capabilities, string keys
          def capabilities
            kinds.transform_values { |binding| LegacyProfile.shaped(binding) }
          end

          # @return [Hash] the capabilities, each entry with its contract (the default profile's)
          def contract_capabilities
            capabilities.transform_values { |entry| LegacyProfile.with_contract(entry) }
          end

          # @return [Array<String>] the keys of a binding the contract has no place for, as +kind.key+
          def dropped
            kinds.flat_map { |kind, binding| LegacyProfile.dropped_keys(kind, binding) }
          end

          private

          def kinds = body.except(*PLATFORM)
        end
      end
    end
  end
end
