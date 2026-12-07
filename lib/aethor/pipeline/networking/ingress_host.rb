# frozen_string_literal: true

require_relative "../../adapters/hooks"
require_relative "../pack/workspace/namespace"
require_relative "ingress_adapters"

module Aethor
  module Pipeline
    module Networking
      # What the ingress service needs to know about this machine, and the fitting of its Compose
      # service to it: the workspace namespace (the Compose project and network) and the socket of the
      # active Docker context.
      #
      # The adapter does the editing, through its optional hooks +join_network+ and +use_docker_socket+;
      # an adapter without them is left as it is.
      IngressHost = Data.define(:namespace, :docker_socket) do
        # @param namespace [String, nil]
        # @param docker_socket [String, nil]
        def initialize(namespace: nil, docker_socket: nil)
          super
        end

        # @param compose [Hash] the merged Compose document
        # @param network [Graph::Graph::NetworkPayload, nil]
        # @return [Hash] +compose+
        def fit(compose, network)
          service = self.class.ingress_service(compose, network)
          hooks(IngressAdapters.fetch(network.ingress), service) if service
          compose
        end

        class << self
          # @param docker_socket [String, nil] the socket of the active Docker context
          # @return [IngressHost] for the workspace of this machine
          def for_machine(docker_socket:)
            new(namespace: Pack::Workspace::Namespace.current, docker_socket:)
          end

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
