# frozen_string_literal: true

module Aethor
  module Pipeline
    module Modules
      # Installability of module manifests: a module whose Compose fragment is missing cannot run.
      class Lifecycle
        SCOPE = "pipeline.modules.lifecycle"

        class << self
          # @param document [Document]
          # @return [Boolean]
          def installable?(document)
            document.compose_path&.file? != false
          end

          # @param document [Document]
          # @return [Array<String>]
          def installability_errors(document)
            return [] if installable?(document)

            [I18n.t("#{SCOPE}.not_installable", name: document.metadata.name)]
          end
        end
      end
    end
  end
end
