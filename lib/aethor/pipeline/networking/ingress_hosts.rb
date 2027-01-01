# frozen_string_literal: true

require_relative "../modules/registry"
require_relative "ingress_wiring"
require_relative "service_discovery"

module Aethor
  module Pipeline
    module Networking
      # The hosts the workspace's ingress will route, read before the routes are wired (the Compose document is not
      # changed): those the services declare ({IngressWiring.route}), those of the modules' endpoints and the ingress
      # dashboard's (+<ingress>.<domain>+). The certificate of the workspace names these and no others ({TlsPolicy}).
      module IngressHosts
        module_function

        # @param compose [Hash] the Compose document, not wired yet
        # @param graph [Graph::Graph]
        # @param registry [Modules::Registry]
        # @return [Array<String>] none without an ingress
        def of(compose, graph:, registry: Modules::Registry.load)
          network = graph.node("network:platform")&.payload
          ingress = network&.ingress
          return [] unless ingress

          endpoints = ServiceDiscovery.endpoints(graph:, registry:)
          [*declared(compose), *endpoints.map(&:host), "#{ingress}.#{network.domain}"].compact.uniq
        end

        # @param compose [Hash]
        # @return [Array<String>] the host of each route a service declares
        def declared(compose)
          key = IngressWiring::ROUTE_KEY
          Hash(compose[:services] || compose["services"]).values.filter_map do |service|
            route = service[key] || service[key.to_s] if service.is_a?(Hash)
            route[:host] || route["host"] if route.is_a?(Hash)
          end
        end
      end
    end
  end
end
