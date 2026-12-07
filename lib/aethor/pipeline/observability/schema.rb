# frozen_string_literal: true

require "pathname"

require_relative "../../adapters/registry"
require_relative "../rendering/schema"

module Aethor
  module Pipeline
    module Observability
      # Constants for metrics, dashboards, and tracing orchestration.
      module Schema
        # Names of observability platform modules, from the capability adapters.
        module ModuleNames
          class << self
            # @param kind [Symbol]
            # @return [Class] the default adapter of the kind
            def adapter(kind) = Aethor::Adapters::Registry.default_adapter(kind)
          end

          METRICS_MODULE = adapter(:metrics).module_name
          DASHBOARDS_MODULE = adapter(:dashboards).module_name
          TRACING_MODULE = adapter(:tracing).module_name
          TRACING_BACKEND_MODULE = adapter(:tracing_backend).module_name
        end

        # Default ports and scrape settings keyed by module name.
        module Defaults
          DEFAULT_PORTS = %i[metrics dashboards tracing tracing_backend].to_h do |kind|
            service = ModuleNames.adapter(kind)
            [service.module_name, service.port]
          end.freeze

          SCRAPE_TARGETS = {
            ModuleNames::METRICS_MODULE => { path: ModuleNames.adapter(:metrics).metrics_path },
          }.freeze
        end

        # Tracing environment injected into traced services.
        module Tracing
          TRACING_ENV = ModuleNames.adapter(:tracing).service_environment.freeze

          TRACING_EXCLUDED_MODULES = [
            ModuleNames::METRICS_MODULE,
            ModuleNames::DASHBOARDS_MODULE,
            ModuleNames::TRACING_MODULE,
            ModuleNames::TRACING_BACKEND_MODULE,
          ].freeze
        end

        include ModuleNames
        include Defaults
        include Tracing

        class << self
          # @return [Pathname]
          def config_dir
            Pathname(Rendering::Schema.output_dir).join("observability")
          end

          # @return [Pathname]
          def metrics_config_file
            config_dir.join(ModuleNames.adapter(:metrics).config_file)
          end

          # @return [Pathname]
          def dashboards_provisioning_dir
            config_dir.join(ModuleNames.adapter(:dashboards).provisioning_dir)
          end

          # @return [Pathname]
          def dashboards_datasource_file
            dashboards = ModuleNames.adapter(:dashboards)
            dashboards_provisioning_dir.join(dashboards.datasource_file(ModuleNames.adapter(:metrics)))
          end

          # @return [Hash] the datasource document of the dashboards tool, pointing at the metrics backend
          def dashboards_datasource
            ModuleNames.adapter(:dashboards).datasource_config(ModuleNames.adapter(:metrics).datasource)
          end

          # @return [Pathname]
          def tracing_config_file
            config_dir.join(ModuleNames.adapter(:tracing).config_file)
          end
        end
      end
    end
  end
end
