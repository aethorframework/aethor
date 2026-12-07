# frozen_string_literal: true

require_relative "../../base"

module Aethor
  module Interactors
    module Steps
      module Repositories
        # The question of +aethor sync --fresh+, before any clone is deleted: the clones may hold work that
        # is not pushed. A no stops the verb with exit 0; without a terminal and without +--yes+ it fails
        # with the command to run, and nothing is deleted.
        class ConfirmFresh < Base
          SCOPE = "interactors.steps.repositories.confirm_fresh"

          def call
            case consent.fresh_clones
            when :declined then decline
            when :unattended then context.fail!(error: translate(:unattended))
            end
          end

          private

          def decline
            say_status(:warn, translate(:declined), :yellow)
            halt
          end
        end
      end
    end
  end
end
