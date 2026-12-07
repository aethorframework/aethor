# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Observability
      # Builds the scrape configuration of the metrics backend; the adapter knows its format.
      class ScrapeConfig
        class << self
          # @param targets [Array<ScrapeTarget>]
          # @return [Hash]
          def build(targets)
            new(targets).build
          end
        end

        # @param targets [Array<ScrapeTarget>]
        def initialize(targets)
          @targets = targets
        end

        # @return [Hash]
        def build
          Schema::ModuleNames.adapter(:metrics).config(scrape_configs)
        end

        private

        attr_reader :targets

        # @return [Array<Hash>]
        def scrape_configs
          targets.map(&:scrape_config_entry)
        end
      end
    end
  end
end
