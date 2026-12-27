# frozen_string_literal: true

require_relative "selection"

module Aethor
  module Pipeline
    module Observability
      # Injects the trace exporter environment of the tracing adapter into compose services.
      class TracingWiring
        # Builds and applies the trace exporter environment of the selected tracing adapter to compose services;
        # the observability stack itself is not traced.
        TracingEnvironment = Data.define(:selection) do
          # @param module_name [String]
          # @param service [Hash]
          # @return [Hash]
          def for_service(module_name, service)
            tracing.service_environment.merge(
              TracingWiring.environment_of(service),
              tracing.service_name_environment(module_name),
            )
          end

          # @return [Class] the selected tracing adapter
          def tracing
            selection.tracing
          end

          # @param services [Hash]
          # @param service_key [Symbol, String]
          # @return [void]
          def wire(services, service_key)
            module_name = service_key.to_s
            return if selection.module_names.include?(module_name)

            service = services[service_key]
            return unless service.is_a?(Hash)

            services[service_key] = service.merge(environment: for_service(module_name, service))
          end

          # @param services [Hash]
          # @return [void]
          def wire_all(services)
            services.each_key { |service_key| wire(services, service_key) }
          end
        end

        class << self
          # @param service [Hash] a Compose service
          # @return [Hash{String => Object}] the environment it already has, with string keys
          def environment_of(service)
            existing = service[:environment]
            existing.is_a?(Hash) ? existing.transform_keys(&:to_s) : {}
          end

          # @param compose [Hash]
          # @param graph [Graph::Graph]
          # @return [Hash]
          def apply(compose, graph:)
            new(compose, graph:).apply
          end
        end

        # @param compose [Hash]
        # @param graph [Graph::Graph]
        def initialize(compose, graph:)
          @compose = deep_symbolize_keys(compose)
          @graph = graph
        end

        # @return [Hash]
        def apply
          return compose unless tracing_enabled?

          services = compose[:services]
          return compose unless services.is_a?(Hash)

          TracingEnvironment.new(selection:).wire_all(services)
          compose
        end

        private

        attr_reader :compose, :graph

        def selection
          @selection ||= Selection.of(graph)
        end

        # @return [Boolean]
        def tracing_enabled?
          selection.running?(graph, :tracing)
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
