# frozen_string_literal: true

require_relative "../../../base"
require_relative "../../../../workspace/bootstrapped_marker"

module Aethor
  module Interactors
    module Steps
      module Workstation
        module Bootstrap
          # Resolves the gates of the Projects phase ({Init::Projects}) from the bootstrap
          # marker (after install/clone may have cleared it). The stack is always rendered and started so every
          # +aethor init+ converges; project init and skills run only until the marker is set.
          class Gate < Base
            SCOPE = "interactors.steps.workstation.bootstrap.gate"

            def call
              enabled = !Aethor::Workspace::BootstrappedMarker.marked?
              context.initialize_projects = enabled
              context.link_skills = enabled
              announce_skip unless enabled
            end

            private

            def announce_skip
              say_status(:ok, translate(:projects_initialized), :green)
            end
          end
        end
      end
    end
  end
end
