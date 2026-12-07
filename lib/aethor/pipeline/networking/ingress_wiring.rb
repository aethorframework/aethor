# frozen_string_literal: true

require_relative "ingress_adapters"
require_relative "schema"

module Aethor
  module Pipeline
    module Networking
      # Turns aethor's routes into ingress configuration with the ingress adapter.
      #
      # A route is an HTTPS host for a Compose service. It comes from a discovered module
      # ({Endpoint}), or from a service that declared one with {.route} (workspace apps, the apps
      # portal). The ingress service also gets its dashboard at +<ingress>.<domain>+.
      class IngressWiring
        # Compose extension field that declares a route; removed once wired.
        ROUTE_KEY = :"x-aethor-route"

        # One HTTPS host routed to a port of a Compose service.
        Route = Data.define(:service_key, :host, :port) do
          # @param adapter [Class] ingress adapter
          # @return [Hash{String => String}]
          def labels(adapter)
            adapter.route_labels(name: service_key.to_s, host:, port:)
          end
        end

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

          # @param existing [Hash, nil] labels the service already has (keys may be symbols)
          # @param added [Hash{String => String}]
          # @return [Hash{String => String}]
          def merged_labels(existing, added)
            Hash(existing).transform_keys(&:to_s).merge(added)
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

          routes.each { |route| add_labels(route.service_key, route.labels(adapter)) }
          add_dashboard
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

        def add_dashboard
          ingress = network.ingress
          add_labels(ingress.to_sym, adapter.dashboard_labels(host: "#{ingress}.#{network.domain}"))
        end

        def add_labels(key, labels)
          service = services[key]
          return unless service.is_a?(Hash) && !labels.empty?

          services[key] = service.merge(labels: self.class.merged_labels(service[:labels], labels))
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
