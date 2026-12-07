# frozen_string_literal: true

require_relative "../resolution/schema"

module Aethor
  module Pipeline
    module Modules
      # Maps graph capability ids to module manifest provides tokens.
      module CapabilityTokens
        OBSERVABILITY_FACET_MODULES = Resolution::Schema::OBSERVABILITY_FACET_MODULES

        module_function

        # @param capability_id [Symbol]
        # @param module_name [String]
        # @return [String, nil]
        def for(capability_id:, module_name:)
          case capability_id
          when :observability
            OBSERVABILITY_FACET_MODULES.key(module_name)&.to_s
          when :ingress then "ingress"
          when :tls then "tls"
          when :tracing then "tracing"
          else capability_id.to_s
          end
        end
      end
    end
  end
end
