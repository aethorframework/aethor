# frozen_string_literal: true

require_relative "../../adapters/hooks"
require_relative "ingress_adapters"
require_relative "ingress_plan"
require_relative "schema"

module Aethor
  module Pipeline
    module Networking
      # Turns aethor's routes into ingress configuration: a plan of the routes and the dashboard
      # ({IngressPlan}) the ingress adapter renders.
      #
      # A route is an HTTPS host for a Compose service. It comes from a discovered module
      # ({Endpoint}), or from a service that declared one with {.route} (workspace apps, the apps
      # portal). The ingress service also gets its dashboard at +<ingress>.<domain>+.
      class IngressWiring
        # Compose extension field that declares a route; removed once wired.
        ROUTE_KEY = :"x-aethor-route"

        # One HTTPS host routed to a port of a Compose service.
        Route = IngressPlan::Route

        class << self
          # @param host [String]
          # @param port [Integer]
          # @return [Hash] fields to merge into a Compose service definition
          def route(host:, port:)
            { ROUTE_KEY => { host:, port: } }
          end

          # @param compose [Hash]
          # @param endpoints [Array<Endpoint>]
          # @param network [Graph::Graph::NetworkPayload, nil]
          # @return [Hash]
          def apply(compose, endpoints:, network:)
            new(compose, endpoints:, network:).apply
          end
        end

        # @param compose [Hash]
        # @param endpoints [Array<Endpoint>]
        # @param network [Graph::Graph::NetworkPayload, nil]
        def initialize(compose, endpoints:, network:)
          @compose = deep_symbolize_keys(compose)
          @endpoints = endpoints
          @network = network
        end

        # @return [Hash]
        def apply
          return compose unless services.is_a?(Hash) && network&.ingress

          ingress = network.ingress
          plan = IngressPlan.for(ingress, routes:, dashboard_host: "#{ingress}.#{network.domain}")
          Aethor::Adapters::Hooks.call(adapter, :render, compose, plan)
          compose
        end

        private

        attr_reader :compose, :endpoints, :network

        def services
          compose[:services]
        end

        def adapter
          @adapter ||= IngressAdapters.fetch(network.ingress)
        end

        # @return [Array<Route>] declared routes (their declaration removed), then module endpoints
        def routes
          declared = services.filter_map do |key, service|
            route = service.delete(ROUTE_KEY) if service.is_a?(Hash)
            Route.new(service_key: key, **route) if route
          end
          declared + endpoints.map do |endpoint|
            Route.new(service_key: endpoint.service_key_for(services), host: endpoint.host, port: endpoint.port)
          end
        end

        # @param hash [Hash]
        # @return [Hash]
        def deep_symbolize_keys(hash)
          hash.each_with_object({}) do |(key, value), result|
            result[key.to_sym] = value.is_a?(Hash) ? deep_symbolize_keys(value) : value
          end
        end
      end
    end
  end
end
