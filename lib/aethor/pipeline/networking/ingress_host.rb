# frozen_string_literal: true

require_relative "../../adapters/hooks"
require_relative "ingress_adapters"
require_relative "ingress_networks"

module Aethor
  module Pipeline
    module Networking
      # What the ingress service needs to know about this machine, and the fitting of its Compose
      # service to it: the workspace namespace (the Compose project and network), the socket of the
      # active Docker context, and the networks made outside the workspace that it joins.
      #
      # The adapter does the editing, through its optional hooks +join_network+ and +use_docker_socket+;
      # an adapter without them is left as it is. Joining the outside networks is plain Compose
      # ({IngressNetworks}).
      IngressHost = Data.define(:namespace, :docker_socket, :networks) do
        # @param namespace [String, nil]
        # @param docker_socket [String, nil]
        # @param networks [Array<String>] from +extension.ingress_networks+
        def initialize(namespace: nil, docker_socket: nil, networks: [])
          super
        end

        # @param compose [Hash] the merged Compose document
        # @param network [Graph::Graph::NetworkPayload, nil]
        # @return [Hash] +compose+
        def fit(compose, network)
          service = self.class.ingress_service(compose, network)
          return compose unless service

          hooks(IngressAdapters.fetch(network.ingress), service)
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

        def hooks(adapter, service)
          Aethor::Adapters::Hooks.call(adapter, :join_network, service, namespace) if namespace
          Aethor::Adapters::Hooks.call(adapter, :use_docker_socket, service, docker_socket) if docker_socket
        end
      end
    end
  end
end
