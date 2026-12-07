# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Steps
      module Stack
        # Stops and removes the container of +context.service+ (its volumes stay), while the rendered stack
        # still has the service. Best effort: a container engine that is not running has nothing to stop.
        class RemoveService < Base
          SCOPE = "interactors.steps.stack.remove_service"

          def call
            unless Pipeline::Runtime::PlatformStack.available?
              return say_status(:ok, translate(:nothing_running, name: service), :green)
            end

            spin(translate(:spinner, name: service)) do |spinner|
              spinner.map_outcome(
                Pipeline::Runtime::PlatformStack.remove(service:),
                { removed: [:success, translate(:removed, name: service)] },
                fallback: [:warn, translate(:not_removed, name: service)],
              )
            end
          end

          private

          def service
            context.service
          end
        end
      end
    end
  end
end
