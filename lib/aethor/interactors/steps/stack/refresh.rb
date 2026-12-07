# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Steps
      module Stack
        # Renders the stack again from the current workspace.yml, so a service that left it is not in the
        # Compose file. Without a running container engine nothing is rendered: the next +aethor up+ does it.
        class Refresh < Base
          SCOPE = "interactors.steps.stack.refresh"

          def call
            return unless Pipeline::Runtime::PlatformStack.available?

            spin(translate(:spinner)) do |spinner|
              spinner.map_outcome(
                Pipeline::Runtime::PlatformStack.refresh,
                { refreshed: [:success, translate(:refreshed)] },
                fallback: [:warn, translate(:failed)],
              )
            end
          end
        end
      end
    end
  end
end
