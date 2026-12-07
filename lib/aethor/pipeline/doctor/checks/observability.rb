# frozen_string_literal: true

require_relative "../../graph/builder"
require_relative "../../observability/engine"
require_relative "../../observability/errors"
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
              Base.error(
                id,
                error.message,
                I18n.t(
                  "#{SCOPE}.resolution",
                  metrics: Observability::Schema::METRICS_MODULE,
                  dashboards: Observability::Schema::DASHBOARDS_MODULE,
                ),
              )
            end
          end
        end
      end
    end
  end
end
