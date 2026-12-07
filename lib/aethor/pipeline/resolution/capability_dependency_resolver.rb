# frozen_string_literal: true

require_relative "../capability_registry"
require_relative "schema"

module Aethor
  module Pipeline
    module Resolution
      # Maps abstract capability dependency tokens to concrete modules from resolution output.
      module CapabilityDependencyResolver
        OBSERVABILITY_FACET_TOKENS = Pipeline::CapabilityRegistry::OBSERVABILITY_FACETS.map(&:to_s).freeze

        module_function

        # @param token [String]
        # @param capabilities [Array<ResolvedDefinition::ResolvedCapability>]
        # @return [Array<String>]
        def modules_for(token, capabilities)
          normalized = token.to_s
          symbol = normalized.to_sym
          if observability_facet?(normalized)
            modules_for_observability_facet(symbol, capabilities)
          else
            modules_for_capability(symbol, capabilities)
          end
        end

        # @param capability_id [Symbol]
        # @param capabilities [Array<ResolvedDefinition::ResolvedCapability>]
        # @return [Array<String>]
        def modules_for_capability(capability_id, capabilities)
          entry = capabilities.find { |capability| capability.id == capability_id }
          return [] unless entry&.status == Schema::STATUS_RESOLVED

          entry.modules
        end

        # @param facet [Symbol]
        # @param capabilities [Array<ResolvedDefinition::ResolvedCapability>]
        # @return [Array<String>]
        def modules_for_observability_facet(facet, capabilities)
          entry = capabilities.find { |capability| capability.id == :observability }
          module_name =
            entry&.status == Schema::STATUS_RESOLVED &&
            Pipeline::CapabilityRegistry.observability_module_for(facet)
          return [] unless module_name && entry.modules.include?(module_name)

          [module_name]
        end

        # @param token [String]
        # @return [Boolean]
        def observability_facet?(token)
          OBSERVABILITY_FACET_TOKENS.include?(token)
        end
      end
    end
  end
end
