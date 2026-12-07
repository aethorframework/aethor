# frozen_string_literal: true

require_relative "../../rendering/schema"
require_relative "../../runtime/discovery"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates the rendered compose artifact on disk.
        class ComposeArtifact
          SCOPE = "pipeline.doctor.checks.compose_artifact"

          class << self
            # @return [Symbol]
            def id
              :compose
            end

            # @return [Symbol]
            def section = :containers

            # @return [Finding]
            def call
              path = ::Aethor::Pipeline::Runtime::Discovery.default_compose_path
              if path.file?
                return Base.ok(id, I18n.t("#{SCOPE}.ok", path: path))
              end

              # Not a problem: `aethor up` renders it.
              Base.ok(id, I18n.t("#{SCOPE}.missing"))
            end
          end
        end
      end
    end
  end
end
