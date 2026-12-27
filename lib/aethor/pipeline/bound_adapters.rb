# frozen_string_literal: true

require_relative "../adapters/hooks"
require_relative "../adapters/registry"

module Aethor
  module Pipeline
    # The adapter a workspace selected for a capability kind: the one that stands for the module the resolved graph
    # binds for it (+capability:<kind>+), asked when aethor renders or runs, not when it loads. Where the workspace
    # binds none, or there is no workspace to ask, it is the kind's default adapter.
    module BoundAdapters
      # What a graph that cannot be built raises; the default adapter answers then.
      GRAPH_ERRORS = [StandardError].freeze

      module_function

      # @param kind [Symbol] a capability kind (+:database+, +:discovery+, +:ingress+...)
      # @param graph [Graph::Graph, nil] the resolved graph; the workspace's own when nil
      # @return [Class]
      def for(kind, graph: current_graph)
        name = module_name(kind, graph)
        (name && adapter_of(kind, name)) || Adapters::Registry.default_adapter(kind)
      end

      # @param kind [Symbol]
      # @param graph [Graph::Graph, nil]
      # @return [String, nil] the module the graph binds for +kind+
      def module_name(kind, graph)
        Array(graph&.node("capability:#{kind}")&.payload&.modules).first&.to_s
      end

      # @param kind [Symbol]
      # @param name [String] a catalog module
      # @return [Class, nil] the adapter of the kind that stands for it
      def adapter_of(kind, name)
        Adapters::Registry.all(kind).find { |adapter| Adapters::Hooks.call(adapter, :module_name) == name }
      end

      # @return [Graph::Graph, nil]
      def current_graph
        require_relative "graph/builder"
        Graph::Builder.build_defaults
      rescue *GRAPH_ERRORS
        nil
      end
    end
  end
end
