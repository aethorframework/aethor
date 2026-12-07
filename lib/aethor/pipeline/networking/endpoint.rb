# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Networking
      # Discovered service endpoint exposed through ingress.
      Endpoint = Data.define(:module_name, :host, :port, :scheme) do
        # @return [String]
        def url
          "#{scheme}://#{host}"
        end

        # @param services [Hash]
        # @return [Symbol, String]
        def service_key_for(services)
          sym_key = module_name.to_sym
          services.key?(sym_key) ? sym_key : module_name.to_s
        end

        class << self
          # @param node [Graph::Node]
          # @param registry [Modules::Registry]
          # @return [Endpoint, nil]
          def from_service_node(node, registry:)
            payload = node.payload
            return unless routable_module?(payload.module_name, registry:)

            new_from_payload(payload)
          end

          # @param payload [Graph::Graph::ServicePayload]
          # @return [Endpoint, nil]
          def new_from_payload(payload)
            port = payload.port
            return unless port

            new(
              module_name: payload.module_name,
              host: payload.host,
              port:,
              scheme: payload.scheme,
            )
          end

          # @param module_name [String]
          # @param registry [Modules::Registry]
          # @return [Boolean]
          def routable_module?(module_name, registry:)
            return false if module_name == Schema::INGRESS_MODULE

            document = registry.find(module_name)
            document && (document.health&.type == "http" || Schema::DEFAULT_PORTS.key?(module_name))
          end
        end
      end
    end
  end
end
