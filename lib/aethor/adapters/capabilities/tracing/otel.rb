# frozen_string_literal: true

require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module Tracing
        # The OpenTelemetry collector: receives the traces of every service and forwards them to the
        # tracing backend.
        class Otel < Service
          CONFIG_FILE = "otel-collector.yml"
          CONTAINER_CONFIG = "/etc/otelcol/config.yml"
          OTLP_HTTP_PORT = 4318
          OTLP_GRPC_PORT = 4317

          class << self
            # @return [String]
            def module_name = "otel"

            # @return [String]
            def display_name = "OpenTelemetry"

            # @return [Integer]
            def port = OTLP_HTTP_PORT

            # @return [String] the backend module it forwards to
            def backend_module = "jaeger"

            # @return [String] the file the stage writes, under the observability directory
            def config_file = CONFIG_FILE

            # @return [String] where the service reads it
            def container_config = CONTAINER_CONFIG

            # @return [Hash{String => String}] the environment that makes a service export its traces
            def service_environment
              {
                "OTEL_EXPORTER_OTLP_ENDPOINT" => "http://#{module_name}:#{port}",
                "OTEL_EXPORTER_OTLP_PROTOCOL" => "http/protobuf",
                "OTEL_TRACES_EXPORTER" => "otlp",
              }
            end

            # @param name [String] the service
            # @return [Hash{String => String}] the variable that names a service in its traces
            def service_name_environment(name)
              {
                "OTEL_SERVICE_NAME" => name,
              }
            end

            # @return [Hash] the collector configuration
            def config
              {
                receivers: {
                  otlp: {
                    protocols: receivers,
                  },
                },
                exporters: {
                  otlp: {
                    endpoint: "#{backend_module}:#{OTLP_GRPC_PORT}",
                    tls: {
                      insecure: true,
                    },
                  },
                },
                service: {
                  pipelines: {
                    traces: {
                      receivers: %w[otlp],
                      exporters: %w[otlp],
                    },
                  },
                },
              }
            end

            private

            def receivers
              {
                grpc: {
                  endpoint: "0.0.0.0:#{OTLP_GRPC_PORT}",
                },
                http: {
                  endpoint: "0.0.0.0:#{OTLP_HTTP_PORT}",
                },
              }
            end
          end
        end
      end
    end
  end
end
