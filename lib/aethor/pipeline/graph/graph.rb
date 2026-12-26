# frozen_string_literal: true

require_relative "model"
require_relative "../../adapters/registry"

module Aethor
  module Pipeline
    module Graph
      # Canonical internal representation of the resolved platform.
      class Graph
        # Profile identifiers carried from resolution.
        Metadata = Data.define(:workspace_name, :platform_name, :profile_name)
        # Capability vertex payload.
        CapabilityPayload = Data.define(:capability_id, :version, :required, :status, :modules)
        # Infrastructure module vertex payload.
        ModulePayload = Data.define(:name)
        # Service endpoint exposed by a module.
        ServicePayload = Data.define(:module_name, :host, :port, :scheme)
        # Container runtime metadata.
        RuntimePayload = Data.define(:implementation)
        # Networking strategy metadata.
        NetworkPayload = Data.define(:domain, :ingress, :dns, :static_hosting) do
          # @param static_hosting [String] the static hosting adapter
          def initialize(domain:, ingress:, dns:, static_hosting: Aethor::Adapters::Registry.ids(:static_hosting).first)
            super
          end
        end
        # Per-module resource limits.
        ResourcePayload = Data.define(:module_name, :memory, :cpu)
        # Secret material metadata.
        SecretPayload = Data.define(:name, :implementation)
        # Shared local admin credentials for compose services.
        CredentialsPayload = Data.define(:user, :password)

        attr_reader :metadata, :nodes, :edges

        # @param metadata [Metadata]
        # @param nodes [Hash{String => Node}]
        # @param edges [Array<Edge>]
        def initialize(metadata:, nodes:, edges:)
          @metadata = metadata
          @nodes = nodes.freeze
          @edges = edges.freeze
          freeze
        end

        # @param id [String]
        # @return [Node, nil]
        def node(id)
          nodes[id]
        end

        # @param kind [Symbol]
        # @return [Array<Node>]
        def nodes_by_kind(kind)
          nodes.values.select { |entry| entry.kind == kind }.sort_by(&:id)
        end

        # @param node_id [String]
        # @param kind [Symbol, nil]
        # @return [Array<Edge>]
        def outgoing_edges(node_id, kind: nil)
          EdgeFilter.call(edges.select { |edge| edge.from_id == node_id }, kind)
        end

        # @param node_id [String]
        # @param kind [Symbol, nil]
        # @return [Array<Edge>]
        def incoming_edges(node_id, kind: nil)
          EdgeFilter.call(edges.select { |edge| edge.to_id == node_id }, kind)
        end
      end

      # Sorts and optionally filters graph edges without touching graph instance state.
      module EdgeFilter
        module_function

        # @param edges [Array<Edge>]
        # @param kind [Symbol, nil]
        # @return [Array<Edge>]
        def call(edges, kind)
          return sort_by_kind_and_target(edges) unless kind

          edges.select { |edge| edge.kind == kind }.sort_by(&:to_id)
        end

        # @param edges [Array<Edge>]
        # @return [Array<Edge>]
        def sort_by_kind_and_target(edges)
          edges.sort_by { |edge| kind_and_target(edge) }
        end

        # @param edge [Edge]
        # @return [Array]
        def kind_and_target(edge)
          [edge.kind, edge.to_id]
        end
      end
    end
  end
end
