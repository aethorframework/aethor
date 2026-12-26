# frozen_string_literal: true

require_relative "selection"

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
          # @param selection [Selection] the observability modules, which are not traced
          # @return [String, nil]
          def missing_error(graph, node, selection)
            module_name = node.payload.module_name
            return if selection.module_names.include?(module_name)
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
          return [] unless graph.node(id(:metrics))

          errors = []
          errors << I18n.t("#{SCOPE}.metrics_must_scrape", metrics: name(:metrics)) unless scrapes_edges?
          errors
        end

        # @return [Array<String>]
        def dashboard_pipeline_errors
          return [] unless graph.node(id(:dashboards))

          errors = []
          unless visualizes_metrics?
            errors << I18n.t(
              "#{SCOPE}.dashboards_must_visualize",
              dashboards: name(:dashboards),
              metrics: name(:metrics),
            )
          end
          errors
        end

        # @return [Array<String>]
        def tracing_pipeline_errors
          return [] unless graph.node(id(:tracing))

          errors = []
          unless exports_to_backend?
            errors << I18n.t(
              "#{SCOPE}.tracing_must_export",
              tracing: name(:tracing),
              backend: name(:tracing_backend),
            )
          end
          errors.concat(missing_trace_collection_errors)
          errors
        end

        # @return [Boolean]
        def scrapes_edges?
          graph.outgoing_edges(id(:metrics), kind: :scrapes).any?
        end

        # @return [Boolean]
        def visualizes_metrics?
          graph.outgoing_edges(id(:dashboards), kind: :visualizes).any? do |edge|
            edge.to_id == id(:metrics)
          end
        end

        # @return [Boolean]
        def exports_to_backend?
          graph.outgoing_edges(id(:tracing), kind: :exports).any? do |edge|
            edge.to_id == id(:tracing_backend)
          end
        end

        # @return [Array<String>]
        def missing_trace_collection_errors
          return [] unless graph.node(id(:tracing))

          graph.nodes_by_kind(:service).filter_map { |node| TraceCollection.missing_error(graph, node, selection) }
        end

        # @return [Selection]
        def selection
          @selection ||= Selection.of(graph)
        end

        # @param kind [Symbol]
        # @return [String] the module of the kind's selected adapter
        def name(kind)
          selection.module_name(kind)
        end

        # @param kind [Symbol]
        # @return [String] the graph id of the kind's selected module
        def id(kind)
          Graph::Node.id_for(:module, name(kind))
        end
      end
    end
  end
end
