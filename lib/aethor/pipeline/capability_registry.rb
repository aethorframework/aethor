# frozen_string_literal: true

require_relative "../adapters/registry"

module Aethor
  module Pipeline
    # Maps abstract platform capabilities to allowed catalog modules.
    #
    # Single vocabulary source for capability ids, observability facets, and
    # known module names.
    class CapabilityRegistry
      # Capability vocabulary.
      module Capabilities
        SIMPLE_CAPABILITIES = %i[
          database
          cache
          messaging
          storage
          mail
          discovery
          ingress
          gateway
          tls
        ].freeze

        OBSERVABILITY_FACETS = %i[
          metrics
          dashboards
          tracing
        ].freeze

        # Top-level capability ids including the observability parent.
        CAPABILITIES = (SIMPLE_CAPABILITIES + %i[observability]).freeze

        # Tokens modules may list under `provides:` (leaves, not the observability parent).
        PROVIDES_TOKENS = (
          SIMPLE_CAPABILITIES.map(&:to_s) + OBSERVABILITY_FACETS.map(&:to_s)
        ).uniq.freeze
      end

      # Catalog module names per capability, from the default adapter of each
      # ({Aethor::Adapters::Registry}).
      module Modules
        class << self
          # @param capability [Symbol]
          # @return [String]
          def of(capability)
            Aethor::Adapters::Registry.default_adapter(capability).module_name
          end
        end

        CAPABILITY_MODULES =
          Capabilities::SIMPLE_CAPABILITIES
            .to_h { |capability| [capability, of(capability)] }
            .freeze
        OBSERVABILITY_MODULES =
          Capabilities::OBSERVABILITY_FACETS
            .to_h { |facet| [facet, of(facet)] }
            .freeze
        MODULES = Aethor::Adapters::Registry.services.map(&:module_name).freeze
      end

      # Supported runtimes.
      module Providers
        RUNTIMES = Aethor::Adapters::Registry.ids(:runtime).map(&:to_sym).freeze
      end

      include Capabilities
      include Modules
      include Providers

      class << self
        # @param facet [Symbol]
        # @return [String, nil]
        def observability_module_for(facet)
          Modules::OBSERVABILITY_MODULES[facet.to_sym]
        end

        # @param name [String]
        # @return [Boolean]
        def known_module?(name)
          Modules::MODULES.include?(name.to_s)
        end
      end
    end
  end
end
