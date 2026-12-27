# frozen_string_literal: true

require "pathname"

require_relative "../rendering/schema"
require_relative "selection"

module Aethor
  module Pipeline
    module Observability
      # Ports, scrape settings and file locations of the observability stage. What a profile runs is its
      # {Selection}; the ports and scrape settings cover every adapter of each kind, keyed by its module.
      module Schema
        class << self
          # @return [Hash{String => Integer}] the port of every observability adapter, by module
          def default_ports
            Selection.members.flat_map { |kind| Selection.adapters(kind) }.to_h do |service|
              [service.module_name, service.port]
            end
          end

          # @return [Hash{String => Hash}] where every metrics adapter is scraped (+path+), by module
          def scrape_targets
            Selection.adapters(:metrics).to_h { |metrics| [metrics.module_name, { path: metrics.metrics_path }] }
          end

          # @return [Pathname]
          def config_dir
            Pathname(Rendering::Schema.output_dir).join("observability")
          end

          # @param selection [Selection]
          # @return [Pathname]
          def metrics_config_file(selection)
            config_dir.join(selection.metrics.config_file)
          end

          # @param selection [Selection]
          # @return [Pathname]
          def dashboards_provisioning_dir(selection)
            config_dir.join(selection.dashboards.provisioning_dir)
          end

          # @param selection [Selection]
          # @return [Pathname]
          def dashboards_datasource_file(selection)
            dashboards_provisioning_dir(selection).join(selection.dashboards.datasource_file(selection.metrics))
          end

          # @param selection [Selection]
          # @return [Hash] the datasource document of the dashboards tool, pointing at the metrics backend
          def dashboards_datasource(selection)
            selection.dashboards.datasource_config(selection.metrics.datasource)
          end

          # @param selection [Selection]
          # @return [Pathname]
          def tracing_config_file(selection)
            config_dir.join(selection.tracing.config_file)
          end
        end
      end
    end
  end
end
