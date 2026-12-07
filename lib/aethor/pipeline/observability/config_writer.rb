# frozen_string_literal: true

require "yaml"
require "fileutils"

require_relative "scrape_config"
require_relative "schema"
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
          return false unless metrics_enabled?

          MetricsConfig.write(graph:)
        end

        def write_dashboards_datasource
          return false unless dashboards_enabled?

          file = Schema.dashboards_datasource_file
          file.dirname.mkpath
          file.write(self.class.dump_yaml(Schema.dashboards_datasource))
          true
        end

        def write_tracing_config
          return false unless tracing_enabled?

          Schema.config_dir.mkpath
          Schema.tracing_config_file.write(self.class.dump_yaml(Schema::ModuleNames.adapter(:tracing).config))
          true
        end

        def metrics_enabled?
          graph.node(Graph::Node.id_for(:module, Schema::METRICS_MODULE))
        end

        def dashboards_enabled?
          graph.node(Graph::Node.id_for(:module, Schema::DASHBOARDS_MODULE))
        end

        def tracing_enabled?
          graph.node(Graph::Node.id_for(:module, Schema::TRACING_MODULE))
        end

        # Writes the scrape configuration of the metrics backend when targets exist.
        module MetricsConfig
          module_function

          # @param graph [Graph::Graph]
          # @return [Boolean]
          def write(graph:)
            targets = TargetDiscovery.targets(graph:)
            return false if targets.empty?

            persist!(ConfigWriter.dump_yaml(ScrapeConfig.build(targets)))
            true
          end

          # @param content [String]
          # @return [void]
          def persist!(content)
            Schema.config_dir.mkpath
            path = Schema.metrics_config_file
            # Docker bind-mounts create a directory when the host path is missing.
            FileUtils.rm_rf(path) if path.directory?
            path.write(content)
          end
        end
      end
    end
  end
end
