# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../adapters/runtime/docker/artifact_remover"

module Aethor
  module Interactors
    module Steps
      module Workspace
        # Removes the per-user state and data directories of aethor.
        #
        # The state directory holds the install preferences, locale, bootstrap marker and
        # installation binding; the data directory holds the skills copy. Each removal reports
        # removed, missing or failed and the next one runs regardless. Workspace packs, clones
        # and host tools are not touched.
        class RemoveArtifacts < Base
          SCOPE = "interactors.steps.workspace.remove_artifacts"

          def call
            say_status(:system, translate(:starting), :cyan)
            Adapters::Runtime::Docker::ArtifactRemover.targets.each do |key, path|
              report_artifact(translate("labels.#{key}", path:)) do
                Adapters::Runtime::Docker::ArtifactRemover.remove(path)
              end
            end
          end

          private

          def report_artifact(label)
            spin(translate(:spinning, label:)) do |spinner|
              spinner.map_outcome(yield, artifact_outcomes(label), fallback: [:warn, translate(:fallback, label:)])
            end
          end

          def artifact_outcomes(label)
            {
              removed: [:success, translate(:removed, label:)],
              missing: [:warn, translate(:missing, label:)],
            }
          end
        end
      end
    end
  end
end
