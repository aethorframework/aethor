# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Observability
      # A target the metrics backend scrapes, derived from the platform graph.
      ScrapeTarget = Data.define(:job_name, :host, :port, :metrics_path) do
        # @param metrics [Class] the selected metrics adapter, which knows the format of a job
        # @return [Hash]
        def scrape_config_entry(metrics)
          metrics.scrape_job(name: job_name, address: "#{host}:#{port}", path: metrics_path)
        end

        class << self
          # @param node [Graph::Node]
          # @return [ScrapeTarget, nil]
          def from_service_node(node)
            payload = node.payload
            scrape = Schema.scrape_targets[payload.module_name]
            return unless scrape

            new_from_payload(payload, scrape)
          end

          # @param payload [Graph::Graph::ServicePayload]
          # @param scrape [Hash]
          # @return [ScrapeTarget, nil]
          def new_from_payload(payload, scrape)
            port = payload.port
            return unless port

            module_name = payload.module_name
            new(job_name: module_name, host: module_name, port:, metrics_path: scrape[:path])
          end
        end
      end
    end
  end
end
