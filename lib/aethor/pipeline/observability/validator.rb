# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Observability
      # Validates observability graph invariants.
      class Validator
        SCOPE = "pipeline.observability.validator"

        # Detects services missing trace collection wiring.
        module TraceCollection
          module_function

          # @param graph [Graph::Graph]
          # @param node [Graph::Node]
          # @return [String, nil]
          def missing_error(graph, node)
            module_name = node.payload.module_name
            return if Schema::TRACING_EXCLUDED_MODULES.include?(module_name)
            return if graph.outgoing_edges(node.id, kind: :collects).any?

            I18n.t("#{Validator::SCOPE}.not_wired_for_traces", module_name:)
          end
        end

        class << self
          # @param graph [Graph::Graph]
          # @return [Array<String>]
          def validate(graph)
            new(graph).validate
          end
        end

        # @param graph [Graph::Graph]
        def initialize(graph)
          @graph = graph
        end

        # @return [Array<String>]
        def validate
          errors = []
          errors.concat(metrics_pipeline_errors)
          errors.concat(dashboard_pipeline_errors)
          errors.concat(tracing_pipeline_errors)
          errors
        end

        private

        attr_reader :graph

        # @return [Array<String>]
        def metrics_pipeline_errors
          return [] unless graph.node(metrics_id)

          errors = []
          errors << I18n.t("#{SCOPE}.metrics_must_scrape", metrics: Schema::METRICS_MODULE) unless scrapes_edges?
          errors
        end

        # @return [Array<String>]
        def dashboard_pipeline_errors
          return [] unless graph.node(dashboards_id)

          errors = []
          unless visualizes_metrics?
            errors << I18n.t(
              "#{SCOPE}.dashboards_must_visualize",
              dashboards: Schema::DASHBOARDS_MODULE,
              metrics: Schema::METRICS_MODULE,
            )
          end
          errors
        end

        # @return [Array<String>]
        def tracing_pipeline_errors
          return [] unless graph.node(tracing_id)

          errors = []
          unless exports_to_backend?
            errors << I18n.t(
              "#{SCOPE}.tracing_must_export",
              tracing: Schema::TRACING_MODULE,
              backend: Schema::TRACING_BACKEND_MODULE,
            )
          end
          errors.concat(missing_trace_collection_errors)
          errors
        end

        # @return [Boolean]
        def scrapes_edges?
          graph.outgoing_edges(metrics_id, kind: :scrapes).any?
        end

        # @return [Boolean]
        def visualizes_metrics?
          graph.outgoing_edges(dashboards_id, kind: :visualizes).any? do |edge|
            edge.to_id == metrics_id
          end
        end

        # @return [Boolean]
        def exports_to_backend?
          graph.outgoing_edges(tracing_id, kind: :exports).any? do |edge|
            edge.to_id == tracing_backend_id
          end
        end

        # @return [Array<String>]
        def missing_trace_collection_errors
          return [] unless graph.node(tracing_id)

          graph.nodes_by_kind(:service).filter_map { |node| TraceCollection.missing_error(graph, node) }
        end

        # @return [String]
        def metrics_id
          @metrics_id ||= Graph::Node.id_for(:module, Schema::METRICS_MODULE)
        end

        # @return [String]
        def dashboards_id
          @dashboards_id ||= Graph::Node.id_for(:module, Schema::DASHBOARDS_MODULE)
        end

        # @return [String]
        def tracing_id
          @tracing_id ||= Graph::Node.id_for(:module, Schema::TRACING_MODULE)
        end

        # @return [String]
        def tracing_backend_id
          @tracing_backend_id ||= Graph::Node.id_for(:module, Schema::TRACING_BACKEND_MODULE)
        end
      end
    end
  end
end
