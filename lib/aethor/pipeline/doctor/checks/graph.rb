# frozen_string_literal: true

require_relative "../../graph/builder"
require_relative "../../graph/validator"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates the platform graph invariants.
        class Graph
          SCOPE = "pipeline.doctor.checks.graph"

          class << self
            # @return [Symbol]
            def id
              :graph
            end

            # @return [Finding]
            def call
              graph = ::Aethor::Pipeline::Graph::Builder.build_defaults
              errors = ::Aethor::Pipeline::Graph::Validator.validate(graph)
              return Base.ok(id, I18n.t("#{SCOPE}.ok")) if errors.empty?

              Base.error(
                id,
                errors.join("; "),
                I18n.t("#{SCOPE}.resolution"),
              )
            end
          end
        end
      end
    end
  end
end
