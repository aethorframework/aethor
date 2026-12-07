# frozen_string_literal: true

require_relative "../graph/model"
require_relative "../resolution/schema"
require_relative "capability_tokens"
require_relative "lifecycle"

module Aethor
  module Pipeline
    module Modules
      # Binds platform graph module nodes to registry manifests.
      class Binder
        SCOPE = "pipeline.modules.binder"

        # Result of binding a graph to the module registry.
        Binding = Data.define(:graph, :registry, :modules)

        class << self
          # @param inputs [Hash] +:graph+ ({Graph::Graph}) and +:registry+ ({Registry})
          # @return [Binding]
          # @raise [ValidationError]
          def bind(**inputs)
            new(**inputs).bind
          end

          # @param inputs [Hash] +:graph+ ({Graph::Graph}) and +:registry+ ({Registry})
          # @return [Array<String>]
          def validate(**inputs)
            new(**inputs).validate
          end
        end

        # @param graph [Graph::Graph]
        # @param registry [Registry]
        def initialize(graph:, registry:)
          @graph = graph
          @registry = registry
        end

        # @return [Binding]
        # @raise [ValidationError]
        def bind
          errors = validate
          raise ValidationError, errors unless errors.empty?

          modules = graph.nodes_by_kind(:module).filter_map do |node|
            registry.find(node.payload.name)
          end

          Binding.new(graph:, registry:, modules:)
        end

        # @return [Array<String>]
        def validate
          graph.nodes_by_kind(:module).flat_map { |node| errors_for(node) }
        end

        private

        attr_reader :graph, :registry

        # @param node [Graph::Node]
        # @return [Array<String>]
        def errors_for(node)
          module_name = node.payload.name
          document = registry.find(module_name)
          return [I18n.t("#{SCOPE}.missing_manifest", module_name:)] unless document

          capability_errors(module_name, document) + Lifecycle.installability_errors(document)
        end

        # @param module_name [String]
        # @param document [Document]
        # @return [Array<String>]
        def capability_errors(module_name, document)
          module_id = Graph::Node.id_for(:module, module_name)
          graph.outgoing_edges(module_id, kind: :provides).filter_map do |edge|
            capability_binding_error(edge, module_name, document)
          end
        end

        # @param edge [Graph::Edge]
        # @param module_name [String]
        # @param document [Document]
        # @return [String, nil]
        def capability_binding_error(edge, module_name, document)
          capability_node = graph.node(edge.to_id)
          token = CapabilityTokens.for(
            capability_id: capability_node.payload.capability_id,
            module_name: module_name,
          )
          return if token.to_s.empty?
          return if document.provides?(token)

          I18n.t("#{SCOPE}.must_provide_capability", module_name:, token:)
        end
      end
    end
  end
end
