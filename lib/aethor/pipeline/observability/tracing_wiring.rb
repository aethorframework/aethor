# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Observability
      # Injects the trace exporter environment of the tracing adapter into compose services.
      class TracingWiring
        # Builds and applies the trace exporter environment for compose services.
        module TracingEnvironment
          module_function

          # @param module_name [String]
          # @param service [Hash]
          # @return [Hash]
          def for_service(module_name, service)
            existing = service[:environment]
            env = existing.is_a?(Hash) ? existing.transform_keys(&:to_s) : {}
            Schema::TRACING_ENV
              .merge(env)
              .merge(Schema::ModuleNames.adapter(:tracing).service_name_environment(module_name))
          end

          # @param services [Hash]
          # @param service_key [Symbol, String]
          # @return [void]
          def wire(services, service_key)
            module_name = service_key.to_s
            return if Schema::TRACING_EXCLUDED_MODULES.include?(module_name)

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

          TracingEnvironment.wire_all(services)
          compose
        end

        private

        attr_reader :compose, :graph

        # @return [Boolean]
        def tracing_enabled?
          graph.node(Graph::Node.id_for(:module, Schema::TRACING_MODULE))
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
