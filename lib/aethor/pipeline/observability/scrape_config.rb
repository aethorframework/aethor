# frozen_string_literal: true

module Aethor
  module Pipeline
    module Observability
      # Builds the scrape configuration of the metrics backend; the adapter knows its format.
      class ScrapeConfig
        class << self
          # @param targets [Array<ScrapeTarget>]
          # @param metrics [Class] the selected metrics adapter
          # @return [Hash]
          def build(targets, metrics:)
            new(targets, metrics).build
          end
        end

        # @param targets [Array<ScrapeTarget>]
        # @param metrics [Class]
        def initialize(targets, metrics)
          @targets = targets
          @metrics = metrics
        end

        # @return [Hash]
        def build
          metrics.config(scrape_configs)
        end

        private

        attr_reader :targets, :metrics

        # @return [Array<Hash>]
        def scrape_configs
          targets.map { |target| target.scrape_config_entry(metrics) }
        end
      end
    end
  end
end
