# frozen_string_literal: true

require_relative "../networking/schema"
require_relative "../observability/schema"
require_relative "../resolution/schema"

module Aethor
  module Pipeline
    module Graph
      # Resolves service endpoint fields for graph service nodes.
      module ServiceEndpoints
        module_function

        # @param definition [Resolution::ResolvedDefinition]
        # @param module_name [String]
        # @return [String]
        def host(definition, module_name)
          domain = definition.network&.domain
          return module_name unless domain

          "#{module_name}.#{domain}"
        end

        # @param module_name [String]
        # @return [Integer, nil]
        def port(module_name)
          Networking::Schema::DEFAULT_PORTS[module_name] ||
            Observability::Schema::DEFAULT_PORTS[module_name]
        end

        # @param definition [Resolution::ResolvedDefinition]
        # @return [String]
        def scheme(definition)
          definition.tls ? Networking::Schema::SCHEME_HTTPS : Networking::Schema::SCHEME_HTTP
        end
      end
    end
  end
end
