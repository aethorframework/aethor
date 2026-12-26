# frozen_string_literal: true

require_relative "../../adapters/registry"
require_relative "../graph/model"

module Aethor
  module Pipeline
    module Observability
      # The observability adapters a workspace's profile selects: for each kind (+metrics+, +dashboards+,
      # +tracing+, +tracing_backend+), the adapter whose module the profile runs, else the kind's default adapter.
      # The module names the stack wires come from here, so another adapter of a kind is wired the same way.
      Selection = Data.define(:metrics, :dashboards, :tracing, :tracing_backend) do
        class << self
          # @param modules [Array<String>] the modules the profile runs
          # @return [Selection]
          def for(modules)
            new(**members.to_h { |kind| [kind, adapter(kind, modules)] })
          end

          # @param graph [Graph::Graph]
          # @return [Selection]
          def of(graph)
            self.for(graph.nodes_by_kind(:module).map { |node| node.payload.name })
          end

          # @param kind [Symbol]
          # @return [Array<Class>] every adapter of the kind, the built-in ones first
          def adapters(kind)
            Adapters::Registry.all(kind)
          end

          private

          def adapter(kind, modules)
            adapters(kind).find { |candidate| modules.include?(candidate.module_name) } ||
              Adapters::Registry.default_adapter(kind)
          end
        end

        # @param kind [Symbol]
        # @return [String] the module of the kind's selected adapter
        def module_name(kind)
          public_send(kind).module_name
        end

        # @param graph [Graph::Graph]
        # @param kind [Symbol]
        # @return [Boolean] whether the graph runs the selected adapter of +kind+
        def running?(graph, kind)
          graph.nodes.key?(Graph::Node.id_for(:module, module_name(kind)))
        end

        # @return [Array<String>] the module of each selected adapter: the observability stack itself, which no
        #   service traces
        def module_names
          to_h.values.map(&:module_name)
        end
      end
    end
  end
end
