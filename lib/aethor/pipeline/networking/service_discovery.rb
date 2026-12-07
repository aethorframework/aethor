# frozen_string_literal: true

require_relative "endpoint"
require_relative "schema"

module Aethor
  module Pipeline
    module Networking
      # Derives routable service endpoints from the platform graph.
      class ServiceDiscovery
        class << self
          # @param graph [Graph::Graph]
          # @param registry [Modules::Registry]
          # @return [Array<Endpoint>]
          def endpoints(graph:, registry:)
            new(graph:, registry:).endpoints
          end
        end

        # @param graph [Graph::Graph]
        # @param registry [Modules::Registry]
        def initialize(graph:, registry:)
          @graph = graph
          @registry = registry
        end

        # @return [Array<Endpoint>]
        def endpoints
          graph.nodes_by_kind(:service).filter_map do |node|
            Endpoint.from_service_node(node, registry:)
          end
        end

        private

        attr_reader :graph, :registry
      end
    end
  end
end
