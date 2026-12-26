# frozen_string_literal: true

require_relative "../../adapters/registry"
require_relative "schema"
require_relative "../bound_adapters"

module Aethor
  module Pipeline
    module Networking
      # Validates networking and TLS invariants on the platform graph.
      class Validator
        SCOPE = "pipeline.networking.validator"

        # Detects whether TLS material secures the ingress module.
        module TlsIngressEdge
          module_function

          # @param edges [Enumerable]
          # @param ingress [String] the ingress module of the network
          # @return [Boolean]
          def secures_ingress?(edges, ingress)
            ingress_id = Graph::Node.id_for(:module, ingress)
            edges.any? do |edge|
              edge.kind == :secures && edge.from_id == "secret:tls" && edge.to_id == ingress_id
            end
          end
        end

        # Validates discovered service nodes expose routable ports.
        module ServiceDiscovery
          module_function

          # @param service [Graph::Node]
          # @return [String, nil]
          def missing_port_error(service)
            payload = service.payload
            return if payload.port

            I18n.t("#{Validator::SCOPE}.missing_routable_port", module_name: payload.module_name)
          end
        end

        class << self
          # @param graph [Graph::Graph]
          # @return [Array<String>]
          def validate(graph)
            new(graph).validate
          end

          # @param graph [Graph::Graph]
          # @return [Boolean]
          def valid?(graph)
            validate(graph).empty?
          end
        end

        # @param graph [Graph::Graph]
        def initialize(graph)
          @graph = graph
        end

        # @return [Array<String>]
        def validate
          [
            network_presence_errors,
            ingress_routing_errors,
            tls_wiring_errors,
            service_discovery_errors,
          ].flatten
        end

        private

        attr_reader :graph

        # @return [Array<String>]
        def network_presence_errors
          return [] unless graph.node("capability:ingress")
          return [] if graph.node("network:platform")

          [I18n.t("#{SCOPE}.ingress_requires_network")]
        end

        # @return [Array<String>]
        def ingress_routing_errors
          error = ingress_routing_error
          error ? [error] : []
        end

        # @return [String, nil]
        def ingress_routing_error
          ingress_module = platform_network_ingress_module
          return unless ingress_module

          module_id = Graph::Node.id_for(:module, ingress_module)
          return if routed_to_ingress?(module_id)

          I18n.t("#{SCOPE}.network_not_routed", ingress_module:)
        end

        # @return [String, nil]
        def platform_network_ingress_module
          graph.node("network:platform")&.payload&.ingress
        end

        # @param module_id [String]
        # @return [Boolean]
        def routed_to_ingress?(module_id)
          graph.outgoing_edges("network:platform", kind: :routes).any? { |edge| edge.to_id == module_id }
        end

        # @return [Array<String>]
        def tls_wiring_errors
          return ingress_without_tls_errors unless graph.node("capability:tls")

          errors = []
          errors << I18n.t("#{SCOPE}.tls_requires_secret") unless graph.node("secret:tls")
          errors << I18n.t("#{SCOPE}.tls_requires_secures_edge") unless secures_ingress?
          errors
        end

        def secures_ingress?
          ingress = platform_network_ingress_module || BoundAdapters.for(:ingress, graph:).module_name
          TlsIngressEdge.secures_ingress?(graph.edges, ingress)
        end

        # Ingress routers always serve HTTPS, so ingress needs certificates.
        #
        # @return [Array<String>]
        def ingress_without_tls_errors
          return [] unless graph.node("capability:ingress")

          [I18n.t("#{SCOPE}.ingress_requires_tls", tls: Aethor::Adapters::Registry.default_adapter(:tls).module_name)]
        end

        # @return [Array<String>]
        def service_discovery_errors
          graph.outgoing_edges("network:platform", kind: :discovers).filter_map do |edge|
            service = graph.node(edge.to_id)
            ServiceDiscovery.missing_port_error(service) if service
          end
        end
      end
    end
  end
end
