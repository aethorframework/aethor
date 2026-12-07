# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Observability
      # Mounts observability configuration volumes on compose services.
      class MetricsWiring
        # Merges read-only observability volume mounts into compose service definitions.
        module VolumeMerge
          # Compose service key plus host/container bind-mount paths.
          Mount = Data.define(:service_key, :host_path, :container_path) do
            class << self
              # @param adapter [Class] an observability adapter
              # @param host_path [Pathname] what the stage wrote for it
              # @param container_path [String] where its service reads it
              # @return [Mount]
              def for(adapter, host_path, container_path)
                new(adapter.module_name.to_sym, host_path.expand_path.to_s, container_path)
              end
            end
          end

          module_function

          # @param service [Hash]
          # @param volume [String]
          # @return [Hash]
          def merge(service, volume)
            volumes = Array(service[:volumes])
            return service if volumes.include?(volume)

            service.merge(volumes: volumes + [volume])
          end

          # @param services [Hash]
          # @param mount [Mount]
          # @return [void]
          def wire(services, mount)
            service_key = mount.service_key
            service = services[service_key]
            return unless service.is_a?(Hash)

            volume = "#{mount.host_path}:#{mount.container_path}:ro"
            services[service_key] = merge(service, volume)
          end
        end

        class << self
          # @param compose [Hash]
          # @param graph [Graph::Graph]
          # @return [Hash]
          def apply(compose, graph:)
            new(compose, graph:).apply
          end
        end

        # @param compose [Hash]
        # @param graph [Graph::Graph]
        def initialize(compose, graph:)
          @compose = deep_symbolize_keys(compose)
          @graph = graph
        end

        # @return [Hash]
        def apply
          services = compose[:services]
          return compose unless services.is_a?(Hash)

          wire_observability_volumes(services)
          compose
        end

        private

        attr_reader :compose, :graph

        # @param services [Hash]
        # @return [void]
        def wire_observability_volumes(services)
          mounts.each { |mount| VolumeMerge.wire(services, mount) }
        end

        # @return [Array<VolumeMerge::Mount>] the configuration each active observability service reads
        def mounts
          [metrics_mount, dashboards_mount, tracing_mount].compact
        end

        def metrics_mount
          return unless metrics_enabled?

          adapter = Schema::ModuleNames.adapter(:metrics)
          VolumeMerge::Mount.for(adapter, Schema.metrics_config_file, adapter.container_config)
        end

        def dashboards_mount
          return unless dashboards_enabled?

          adapter = Schema::ModuleNames.adapter(:dashboards)
          VolumeMerge::Mount.for(adapter, Schema.dashboards_provisioning_dir, adapter.container_provisioning)
        end

        def tracing_mount
          return unless tracing_enabled?

          adapter = Schema::ModuleNames.adapter(:tracing)
          VolumeMerge::Mount.for(adapter, Schema.tracing_config_file, adapter.container_config)
        end

        # @return [Boolean]
        def metrics_enabled?
          graph.node(Graph::Node.id_for(:module, Schema::METRICS_MODULE))
        end

        # @return [Boolean]
        def dashboards_enabled?
          graph.node(Graph::Node.id_for(:module, Schema::DASHBOARDS_MODULE))
        end

        # @return [Boolean]
        def tracing_enabled?
          graph.node(Graph::Node.id_for(:module, Schema::TRACING_MODULE))
        end

        # @param hash [Hash]
        # @return [Hash]
        def deep_symbolize_keys(hash)
          hash.each_with_object({}) do |(key, value), result|
            result[key.to_sym] = value.is_a?(Hash) ? deep_symbolize_keys(value) : value
          end
        end
      end
    end
  end
end
