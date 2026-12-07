# frozen_string_literal: true

require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module Metrics
        # Prometheus: scrapes the services of the stack that expose metrics.
        class Prometheus < Service
          CONFIG_FILE = "prometheus.yml"
          CONTAINER_CONFIG = "/etc/prometheus/prometheus.yml"
          METRICS_PATH = "/metrics"

          class << self
            # @return [String]
            def module_name = "prometheus"

            # @return [Integer]
            def port = 9090

            # @return [Boolean]
            def routed? = true

            # @return [String] the path it scrapes itself at
            def metrics_path = METRICS_PATH

            # @return [String] the file the stage writes, under the observability directory
            def config_file = CONFIG_FILE

            # @return [String] where the service reads it
            def container_config = CONTAINER_CONFIG

            # @param jobs [Array<Hash>] one scrape job per target
            # @return [Hash] the configuration document
            def config(jobs)
              {
                global: {
                  scrape_interval: "15s",
                  evaluation_interval: "15s",
                },
                scrape_configs: jobs,
              }
            end

            # @param name [String]
            # @param address [String] +host:port+
            # @param path [String]
            # @return [Hash] one scrape job
            def scrape_job(name:, address:, path:)
              {
                job_name: name,
                static_configs: [
                  {
                    targets: [address]
                  },
                ],
                metrics_path: path,
              }
            end

            # @return [Hash] how a dashboards tool reads it
            def datasource
              {
                name: "Prometheus",
                type: "prometheus",
                url: "http://#{module_name}:#{port}",
              }
            end
          end
        end
      end
    end
  end
end
