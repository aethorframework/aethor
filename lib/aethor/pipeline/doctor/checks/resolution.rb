# frozen_string_literal: true

require_relative "../../resolution/engine"
require_relative "../../resolution/errors"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates capability resolution across workspace, platform, and environment.
        class Resolution
          SCOPE = "pipeline.doctor.checks.resolution"

          class << self
            # @return [Symbol]
            def id
              :resolution
            end

            # @return [Finding]
            def call
              count = ::Aethor::Pipeline::Resolution::Engine.resolve_defaults.modules.size
              Base.ok(id, I18n.t("#{SCOPE}.ok"), note: I18n.t("#{SCOPE}.note", count:))
            rescue ::Aethor::Pipeline::Resolution::ResolutionError => error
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
