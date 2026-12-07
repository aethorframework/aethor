# frozen_string_literal: true

require_relative "../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Concerns
      # Shared compose-artifact outcomes: with nothing rendered yet, one line that says so and how to start
      # the workspace, and success; an unavailable runtime fails. Including classes keep their own +SCOPE+
      # for the +:missing+ and +:required+ copy.
      module ComposeArtifact
        SHARED_SCOPE = "interactors.concerns.compose_artifact"

        private

        def announce_missing
          say_status(:warn, translate(:missing), :yellow)
        end

        def fail_unavailable
          name = Pipeline::Runtime::PlatformStack.runtime_name
          say_status(:error, translate(:required, name: name), :red)
          say_status(:warn, I18n.t("#{SHARED_SCOPE}.doctor_hint"), :yellow)
          fail_reported(I18n.t("#{SHARED_SCOPE}.unavailable", name: name))
        end
      end
    end
  end
end
