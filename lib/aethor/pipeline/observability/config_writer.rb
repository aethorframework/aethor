# frozen_string_literal: true

require "yaml"
require "fileutils"

require_relative "scrape_config"
require_relative "schema"
require_relative "selection"
require_relative "target_discovery"

module Aethor
  module Pipeline
    module Observability
      # Writes observability configuration files under render/observability.
      class ConfigWriter
        class << self
          # @param graph [Graph::Graph]
          # @return [Boolean]
          def write(graph:)
            new(graph).write
          end

          # Psych dumps symbol keys as `:name:`; the observability tools need string keys.
          # @param document [Hash]
          # @return [String]
          def dump_yaml(document)
            YAML.dump(document, stringify_names: true)
          end
        end

        # @param graph [Graph::Graph]
        def initialize(graph)
          @graph = graph
        end

        # @return [Boolean]
        def write
          writers.map(&:call).any?
        end

        private

        attr_reader :graph

        def writers
          [
            -> { write_metrics_config },
            -> { write_dashboards_datasource },
            -> { write_tracing_config },
          ]
        end

        def write_metrics_config
          return false unless running?(:metrics)

          MetricsConfig.write(graph:, selection:)
        end

        def write_dashboards_datasource
          return false unless running?(:dashboards)

          file = Schema.dashboards_datasource_file(selection)
          file.dirname.mkpath
          file.write(self.class.dump_yaml(Schema.dashboards_datasource(selection)))
          true
        end

        def write_tracing_config
          return false unless running?(:tracing)

          Schema.config_dir.mkpath
          Schema.tracing_config_file(selection).write(self.class.dump_yaml(selection.tracing.config))
          true
        end

        def selection
          @selection ||= Selection.of(graph)
        end

        def running?(kind)
          selection.running?(graph, kind)
        end

        # Writes the scrape configuration of the metrics backend when targets exist.
        module MetricsConfig
          module_function

          # @param graph [Graph::Graph]
          # @param selection [Selection]
          # @return [Boolean]
          def write(graph:, selection:)
            targets = TargetDiscovery.targets(graph:)
            return false if targets.empty?

            persist!(ConfigWriter.dump_yaml(ScrapeConfig.build(targets, metrics: selection.metrics)), selection)
            true
          end

          # @param content [String]
          # @param selection [Selection]
          # @return [void]
          def persist!(content, selection)
            Schema.config_dir.mkpath
            path = Schema.metrics_config_file(selection)
            FileUtils.rm_rf(path) if path.directory?
            path.write(content)
          end
        end
      end
    end
  end
end
