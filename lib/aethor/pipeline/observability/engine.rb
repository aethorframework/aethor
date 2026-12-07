# frozen_string_literal: true

require_relative "config_writer"
require_relative "errors"
require_relative "metrics_wiring"
require_relative "tracing_wiring"
require_relative "validator"

module Aethor
  module Pipeline
    module Observability
      # Orchestrates observability validation, config generation, and compose wiring.
      class Engine
        class << self
          # @param graph [Graph::Graph]
          # @return [void]
          # @raise [ObservabilityError]
          def validate(graph)
            errors = Validator.validate(graph)
            return if errors.empty?

            raise ObservabilityError, errors
          end

          # @param graph [Graph::Graph]
          # @return [Boolean]
          def provision_configs(graph:)
            ConfigWriter.write(graph:)
          end

          # @param compose [Hash]
          # @param graph [Graph::Graph]
          # @return [Hash]
          def wire_compose(compose:, graph:)
            provision_configs(graph:)
            wired = MetricsWiring.apply(compose, graph:)
            TracingWiring.apply(wired, graph:)
          end
        end
      end
    end
  end
end
