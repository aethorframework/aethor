# frozen_string_literal: true

require_relative "../../graph/builder"
require_relative "../../observability/engine"
require_relative "../../observability/errors"
require_relative "../../observability/selection"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates observability pipeline wiring.
        class Observability
          SCOPE = "pipeline.doctor.checks.observability"

          class << self
            # @return [Symbol]
            def id
              :observability
            end

            # @return [Finding]
            def call
              graph = ::Aethor::Pipeline::Graph::Builder.build_defaults
              ::Aethor::Pipeline::Observability::Engine.validate(graph)
              Base.ok(id, I18n.t("#{SCOPE}.ok"))
            rescue ::Aethor::Pipeline::Observability::ObservabilityError => error
              failure(error, ::Aethor::Pipeline::Observability::Selection.of(graph))
            end

            private

            # @param error [Observability::ObservabilityError]
            # @param selection [Observability::Selection] what the profile runs, which the resolution names
            # @return [Finding]
            def failure(error, selection)
              resolution = I18n.t(
                "#{SCOPE}.resolution",
                metrics: selection.module_name(:metrics),
                dashboards: selection.module_name(:dashboards),
              )
              Base.error(id, error.message, resolution)
            end
          end
        end
      end
    end
  end
end
