# frozen_string_literal: true

require_relative "../../adapters/hooks"
require_relative "ingress_adapters"
require_relative "ingress_networks"
require_relative "ingress_plan"

module Aethor
  module Pipeline
    module Networking
      # What the ingress service needs to know about this machine, and the fitting of its Compose
      # service to it: the workspace namespace (the Compose project and network), the socket of the
      # active context of the runtime, and the networks made outside the workspace that it joins.
      #
      # The adapter does the editing from an ingress plan of the namespace and the socket ({IngressPlan}); an
      # adapter that does not render is left as it is. Joining the outside networks is plain Compose
      # ({IngressNetworks}).
      IngressHost = Data.define(:namespace, :socket, :networks) do
        # @param namespace [String, nil]
        # @param socket [String, nil] the runtime's socket ({Runtime::HostHooks#socket})
        # @param networks [Array<String>] from +extension.ingress_networks+
        def initialize(namespace: nil, socket: nil, networks: [])
          super
        end

        # @param compose [Hash] the merged Compose document
        # @param network [Graph::Graph::NetworkPayload, nil]
        # @return [Hash] +compose+
        def fit(compose, network)
          service = self.class.ingress_service(compose, network)
          return compose unless service

          render(compose, network.ingress)
          namespace ? IngressNetworks.new(names: networks, namespace:).join(compose, service) : compose
        end

        class << self
          # @param compose [Hash]
          # @param network [Graph::Graph::NetworkPayload, nil]
          # @return [Hash, nil] the Compose service of the ingress, when there is one
          def ingress_service(compose, network)
            ingress = network&.ingress
            services = compose[:services]
            return unless ingress && services.is_a?(Hash)

            service = services[ingress.to_sym] || services[ingress.to_s]
            service if service.is_a?(Hash)
          end
        end

        private

        def render(compose, ingress)
          plan = IngressPlan.for(ingress, namespace:, socket:)
          Aethor::Adapters::Hooks.call(IngressAdapters.fetch(ingress), :render, compose, plan)
        end
      end
    end
  end
end
