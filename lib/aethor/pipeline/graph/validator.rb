# frozen_string_literal: true

require "tsort"

require_relative "schema"

module Aethor
  module Pipeline
    module Graph
      # Validates platform graph invariants before rendering.
      class Validator
        SCOPE = "pipeline.graph.validator"

        class << self
          # @param graph [Graph]
          # @return [Array<String>]
          def validate(graph)
            new(graph).validate
          end

          # @param graph [Graph]
          # @return [Boolean]
          def valid?(graph)
            validate(graph).empty?
          end
        end

        # @param graph [Graph]
        def initialize(graph)
          @graph = graph
        end

        # @return [Array<String>]
        def validate
          [
            edge_endpoint_errors,
            capability_coverage_errors,
            module_service_errors,
            module_cycle_errors,
          ].flatten
        end

        private

        attr_reader :graph

        # @return [Array<String>]
        def edge_endpoint_errors
          graph.edges.flat_map { |edge| EdgeEndpointChecker.errors_for(edge, graph) }
        end

        # @return [Array<String>]
        def capability_coverage_errors
          graph.nodes_by_kind(:capability).filter_map do |node|
            CapabilityCoverage.error_for(node, graph)
          end
        end

        # @return [Array<String>]
        def module_service_errors
          graph.nodes_by_kind(:module).filter_map do |node|
            ModuleServicePresence.error_for(node, graph)
          end
        end

        # @return [Array<String>]
        def module_cycle_errors
          error = ModuleTopology.new(graph).cycle_error
          error ? [error] : []
        end

        # Validates that edge endpoints reference existing graph nodes.
        module EdgeEndpointChecker
          module_function

          # @param edge [Edge]
          # @param graph [Graph]
          # @return [Array<String>]
          def errors_for(edge, graph)
            [edge.from_id, edge.to_id].filter_map do |node_id|
              missing_node_error(node_id) unless graph.node(node_id)
            end
          end

          # @param node_id [String]
          # @return [String]
          def missing_node_error(node_id)
            I18n.t("#{Validator::SCOPE}.missing_edge_node", node_id:)
          end
        end

        # Detects capabilities that require modules but lack providers.
        module CapabilityCoverage
          module_function

          # @param node [Node]
          # @param graph [Graph]
          # @return [String, nil]
          def error_for(node, graph)
            payload = node.payload
            return if payload.modules.empty?
            return unless payload.required
            return if graph.incoming_edges(node.id, kind: :provides).any?

            I18n.t("#{Validator::SCOPE}.capability_no_provider", capability_id: payload.capability_id)
          end
        end

        # Detects module nodes missing their service endpoint node.
        module ModuleServicePresence
          module_function

          # @param node [Node]
          # @param graph [Graph]
          # @return [String, nil]
          def error_for(node, graph)
            module_name = node.payload.name
            service_id = Node.id_for(:service, module_name)
            return if graph.node(service_id)

            I18n.t("#{Validator::SCOPE}.missing_service_node", module_name:, service_id:)
          end
        end

        # Topological sorter for module dependency validation.
        class ModuleTopology
          include TSort

          # @param graph [Graph]
          def initialize(graph)
            @graph = graph
            @module_names = graph.nodes_by_kind(:module).map { |node| node.payload.name }
          end

          # @return [String, nil]
          def cycle_error
            tsort
            nil
          rescue TSort::Cyclic
            I18n.t("#{Validator::SCOPE}.module_dependency_cycle")
          end

          private

          attr_reader :graph, :module_names

          # @yield [String]
          def tsort_each_node(&block)
            module_names.each(&block)
          end

          # @param module_name [String]
          # @yield [String]
          def tsort_each_child(module_name, &block)
            module_id = Node.id_for(:module, module_name)
            graph.outgoing_edges(module_id, kind: :depends_on).each do |edge|
              dependency = graph.node(edge.to_id)&.payload&.name
              next unless dependency && module_names.include?(dependency)

              yield dependency
            end
          end
        end
      end
    end
  end
end
