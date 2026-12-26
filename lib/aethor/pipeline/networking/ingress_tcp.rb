# frozen_string_literal: true

require_relative "../../adapters/hooks"
require_relative "../../adapters/registry"
require_relative "ingress_adapters"
require_relative "ingress_host"

module Aethor
  module Pipeline
    module Networking
      # TCP routes inside the workspace's ingress for the capabilities an extension names (+extension.ingress_tcp+):
      # each module of those capabilities gets an entrypoint on its own port in the ingress, routing every connection
      # to it. Nothing is published on the host; the routes are for an entry in front of the stacks, which reaches the
      # ingress on a network it joins (+extension.ingress_networks+). The ingress adapter does the editing through its
      # optional hook +tcp_route+; an adapter without it is left as it is.
      IngressTcp = Data.define(:kinds) do
        # @param kinds [Array<Symbol>] capability kinds, such as +:database+
        def initialize(kinds: [])
          super
        end

        # @param compose [Hash] the merged Compose document
        # @param graph [Graph::Graph]
        # @return [Hash] +compose+
        def apply(compose, graph)
          ingress, adapter = self.class.ingress(compose, graph)
          return compose unless ingress

          targets(compose[:services].transform_keys(&:to_s), graph).each do |target, route|
            Aethor::Adapters::Hooks.call(adapter, :tcp_route, ingress, target, route)
          end
          compose
        end

        # @param graph [Graph::Graph]
        # @return [Array<IngressTcp::Route>] each module of the capabilities with its port inside the stack
        def routes(graph)
          modules = kinds.flat_map { |kind| Array(graph.node("capability:#{kind}")&.payload&.modules) }.uniq
          modules.filter_map do |name|
            port = self.class.port(graph, name)
            IngressTcp::Route.new(name: name.to_s, port:) if port
          end
        end

        class << self
          # The port a module listens on inside the stack: its adapter's, else the graph's (an HTTP service's).
          #
          # @param graph [Graph::Graph]
          # @param name [String]
          # @return [Integer, nil]
          def port(graph, name)
            Aethor::Adapters::Registry.service(name)&.port || graph.node("service:#{name}")&.payload&.port
          end

          # @param compose [Hash]
          # @param graph [Graph::Graph]
          # @return [Array(Hash, Class), nil] the Compose service of the ingress and its adapter, when there is one
          def ingress(compose, graph)
            network = graph.node("network:platform")&.payload
            service = IngressHost.ingress_service(compose, network)
            [service, IngressAdapters.fetch(network.ingress)] if service
          end
        end

        private

        # Each route with the Compose service it reaches, when the document has that service.
        # @param services [Hash{String => Object}]
        def targets(services, graph)
          routes(graph).filter_map do |route|
            target = services[route.name]
            [target, route] if target.is_a?(Hash)
          end
        end
      end

      # A module the ingress routes by TCP: its name, which names the entrypoint and the router, and its port inside
      # the stack.
      IngressTcp::Route = Data.define(:name, :port)
    end
  end
end
