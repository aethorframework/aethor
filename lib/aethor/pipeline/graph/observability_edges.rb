# frozen_string_literal: true

module Aethor
  module Pipeline
    module Graph
      # The edges of the observability stage between the modules a profile runs: the metrics backend scrapes,
      # the dashboards read the metrics, the collector exports to the tracing backend and every other module's
      # service sends it its traces. Which module plays each part is the profile's {Observability::Selection}.
      ObservabilityEdges = Data.define(:assembly, :selection) do
        # @return [void]
        def add
          metrics_scrape
          dashboard_visualization
          tracing_pipeline
        end

        private

        def running?(kind)
          assembly.module_active?(name(kind))
        end

        def name(kind)
          selection.module_name(kind)
        end

        def module_id(kind)
          Node.id_for(:module, name(kind))
        end

        def metrics_scrape
          return unless running?(:metrics)

          assembly.add_edge(
            from_id: module_id(:metrics),
            to_id: Node.id_for(:service, name(:metrics)),
            kind: :scrapes,
          )
        end

        def dashboard_visualization
          return unless running?(:dashboards) && running?(:metrics)

          assembly.add_edge(from_id: module_id(:dashboards), to_id: module_id(:metrics), kind: :visualizes)
        end

        def tracing_pipeline
          return unless running?(:tracing)

          tracing = module_id(:tracing)
          assembly.add_edge(from_id: tracing, to_id: module_id(:tracing_backend), kind: :exports)
          (assembly.definition.modules - selection.module_names).each do |module_name|
            assembly.add_edge(from_id: Node.id_for(:service, module_name), to_id: tracing, kind: :collects)
          end
        end
      end
    end
  end
end
