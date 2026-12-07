# frozen_string_literal: true

require_relative "graph"

module Aethor
  module Pipeline
    module Graph
      # Mutable canvas used by node/edge contributors while assembling a {Graph}.
      class Assembly
        class << self
          # @param definition [Resolution::ResolvedDefinition]
          # @param node_pipeline [Array<#call>]
          # @param edge_pipeline [Array<#call>]
          # @return [Graph]
          def assemble(definition, node_pipeline:, edge_pipeline:)
            new(definition).tap do |assembly|
              assembly.run(node_pipeline)
              assembly.run(edge_pipeline)
            end.to_graph
          end
        end

        # @param definition [Resolution::ResolvedDefinition]
        def initialize(definition)
          @definition = definition
          @nodes = {}
          @edges = []
        end

        attr_reader :definition, :nodes, :edges

        # @param id [String]
        # @param kind [Symbol]
        # @param payload [Object]
        # @return [void]
        def add_node(id, kind, payload)
          nodes[id] = Node.new(id:, kind:, payload:)
        end

        # @param from_id [String]
        # @param to_id [String]
        # @param kind [Symbol]
        # @return [void]
        def add_edge(from_id:, to_id:, kind:)
          edges << Edge.new(from_id:, to_id:, kind:)
        end

        # @param module_name [String]
        # @return [Boolean]
        def module_active?(module_name)
          definition.modules.include?(module_name)
        end

        # @return [Array]
        def resolved_capabilities
          definition.capabilities.select { |entry| entry.status == Resolution::Schema::STATUS_RESOLVED }
        end

        # @return [Graph]
        def to_graph
          Graph.new(
            metadata: build_metadata,
            nodes: nodes,
            edges: edges.sort_by { |edge| [edge.kind, edge.from_id, edge.to_id] },
          )
        end

        # @param pipeline [Array<#call>]
        # @return [void]
        def run(pipeline)
          pipeline.each { |step| step.call(self) }
        end

        private

        def build_metadata
          Graph::Metadata.new(**definition.metadata.to_h)
        end
      end
    end
  end
end
