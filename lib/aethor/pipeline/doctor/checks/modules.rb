# frozen_string_literal: true

require_relative "../../graph/builder"
require_relative "../../modules/binder"
require_relative "../../modules/registry"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates module manifest bindings against the platform graph.
        class Modules
          SCOPE = "pipeline.doctor.checks.modules"

          class << self
            # @return [Symbol]
            def id
              :modules
            end

            # @return [Finding]
            def call
              graph = ::Aethor::Pipeline::Graph::Builder.build_defaults
              registry = ::Aethor::Pipeline::Modules::Registry.load
              errors = ::Aethor::Pipeline::Modules::Binder.validate(graph:, registry:)
              return Base.ok(id, I18n.t("#{SCOPE}.ok")) if errors.empty?

              Base.error(id, errors.join("; "), I18n.t("#{SCOPE}.resolution"))
            end
          end
        end
      end
    end
  end
end
