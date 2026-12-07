# frozen_string_literal: true

require_relative "../../graph/builder"
require_relative "../../networking/engine"
require_relative "../../networking/errors"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates networking and TLS wiring.
        class Networking
          SCOPE = "pipeline.doctor.checks.networking"

          class << self
            # @return [Symbol]
            def id
              :networking
            end

            # @return [Finding]
            def call
              graph = ::Aethor::Pipeline::Graph::Builder.build_defaults
              ::Aethor::Pipeline::Networking::Engine.validate(graph)
              Base.ok(id, I18n.t("#{SCOPE}.ok"))
            rescue ::Aethor::Pipeline::Networking::NetworkingError => error
              Base.error(
                id,
                error.message,
                I18n.t("#{SCOPE}.resolution"),
              )
            end
          end
        end
      end
    end
  end
end
