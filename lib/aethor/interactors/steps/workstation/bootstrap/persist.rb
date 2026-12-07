# frozen_string_literal: true

require_relative "../../../base"
require_relative "../../../../workspace/bootstrapped_marker"

module Aethor
  module Interactors
    module Steps
      module Workstation
        module Bootstrap
          # Writes +/.aethor/bootstrapped+ after SoftStart confirms the stack is ready.
          class Persist < Base
            SCOPE = "interactors.steps.workstation.bootstrap.persist"

            def call
              return unless context.stack_ready

              Aethor::Workspace::BootstrappedMarker.mark!
              say_status(:ok, translate(:marked), :green)
            end
          end
        end
      end
    end
  end
end
