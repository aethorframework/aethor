# frozen_string_literal: true

require_relative "../../concerns/holds_workspace_lock"
require_relative "../../steps/stack/action"

module Aethor
  module Interactors
    module Commands
      module Local
        # Stops the local compose stack or a single service (`aethor down`). With +--remove+ it also
        # removes their containers (and the network of the whole stack); the volumes stay.
        class Down < ::Aethor::Interactors::Steps::Stack::Action
          include Interactors::Concerns::HoldsWorkspaceLock

          ACTION = :stop
          SCOPE = "interactors.commands.local.down"

          # What one run does: its action, the prefix of its spinner keys and its outcome keys.
          Mode = Data.define(:action, :prefix, :success, :failure)
          STOP = Mode.new(action: ACTION, prefix: "", success: :stopped, failure: :failed)
          REMOVE = Mode.new(action: :remove, prefix: "remove_", success: :removed, failure: :remove_failed)

          def call = holding_workspace(workspace_claims.stop(service: context.service)) { super }

          private

          def invoke
            stack = Pipeline::Runtime::PlatformStack
            return stack.stop(service:) unless mode == REMOVE

            service ? stack.remove(service:) : stack.down
          end

          def action = mode.action

          def messages
            success = mode.success
            { success => status_message(success), failed: status_message(mode.failure) }
          end

          def start_message
            prefix = mode.prefix
            service ? translate(:"service_#{prefix}spinner", service:) : translate(:"#{prefix}spinner")
          end

          def mode
            options[:remove] == true ? REMOVE : STOP
          end
        end
      end
    end
  end
end
