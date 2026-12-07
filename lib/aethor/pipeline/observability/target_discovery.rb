# frozen_string_literal: true

require_relative "scrape_target"
require_relative "schema"

module Aethor
  module Pipeline
    module Observability
      # Derives the scrape targets of the metrics backend from the platform graph.
      class TargetDiscovery
        class << self
          # @param graph [Graph::Graph]
          # @return [Array<ScrapeTarget>]
          def targets(graph:)
            new(graph).targets
          end
        end

        # @param graph [Graph::Graph]
        def initialize(graph)
          @graph = graph
        end

        # @return [Array<ScrapeTarget>]
        def targets
          return [] unless metrics_enabled?

          graph.nodes_by_kind(:service).filter_map do |node|
            ScrapeTarget.from_service_node(node)
          end
        end

        private

        attr_reader :graph

        # @return [Boolean]
        def metrics_enabled?
          graph.node(Graph::Node.id_for(:module, Schema::METRICS_MODULE))
        end
      end
    end
  end
end
