# frozen_string_literal: true

require_relative "../../adapters/hooks"
require_relative "../../adapters/registry"
require_relative "ingress_adapters"
require_relative "ingress_host"
require_relative "ingress_plan"

module Aethor
  module Pipeline
    module Networking
      # TCP routes inside the workspace's ingress for the capabilities an extension names (+extension.ingress_tcp+):
      # each module of those capabilities gets an entrypoint on its own port in the ingress, routing every connection
      # to it. Nothing is published on the host; the routes are for an entry in front of the stacks, which reaches the
      # ingress on a network it joins (+extension.ingress_networks+). The ingress adapter renders them from an ingress
      # plan ({IngressPlan}); an adapter that does not render is left as it is.
      IngressTcp = Data.define(:kinds) do
        # @param kinds [Array<Symbol>] capability kinds, such as +:database+
        def initialize(kinds: [])
          super
        end

        # @param compose [Hash] the merged Compose document
        # @param graph [Graph::Graph]
        # @return [Hash] +compose+
        def apply(compose, graph)
          network = graph.node("network:platform")&.payload
          return compose unless IngressHost.ingress_service(compose, network)

          render(compose, network.ingress, graph)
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

        # @param compose [Hash]
        # @param ingress [String]
        # @param graph [Graph::Graph]
        # @return [void]
        def render(compose, ingress, graph)
          plan = IngressPlan.for(ingress, tcp_routes: routes(graph))
          Aethor::Adapters::Hooks.call(IngressAdapters.fetch(ingress), :render, compose, plan)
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
        end
      end

      # A module the ingress routes by TCP: its name, which names the entrypoint and the router, and its port inside
      # the stack.
      IngressTcp::Route = Data.define(:name, :port)
    end
  end
end
