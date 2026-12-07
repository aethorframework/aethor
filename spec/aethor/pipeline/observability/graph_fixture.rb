# frozen_string_literal: true

module PlatformSpecSupport
  # Builds a small platform graph with module and service nodes.
  class GraphFixture
    GRAPH = Aethor::Pipeline::Graph

    # @param modules [Array<String>]
    # @param services [Hash{String => Integer}] module name to port
    def initialize(modules:, services:)
      @modules = modules
      @services = services
    end

    # @return [Aethor::Pipeline::Graph::Graph]
    def graph
      nodes = [*module_nodes, *service_nodes].to_h { |node| [node.id, node] }
      GRAPH::Graph.new(metadata: nil, nodes:, edges: [])
    end

    private

    def module_nodes
      @modules.map do |name|
        GRAPH::Node.new(id: GRAPH::Node.id_for(:module, name), kind: :module, payload: GRAPH::Graph::ModulePayload.new(name:))
      end
    end

    def service_nodes
      @services.map do |name, port|
        payload = GRAPH::Graph::ServicePayload.new(module_name: name, host: name, port:, scheme: "http")
        GRAPH::Node.new(id: GRAPH::Node.id_for(:service, name), kind: :service, payload:)
      end
    end
  end
end
