# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/holds_workspace_lock"
require_relative "../../steps/repositories/delete_clone"
require_relative "../../steps/stack/refresh"
require_relative "../../steps/stack/remove_service"
require_relative "../../steps/workspace/drop_repository"
require_relative "../../steps/workspace/plan_removal"

module Aethor
  module Interactors
    module Commands
      module Workspace
        # Takes a service out of the workspace (`aethor remove NAME`).
        #
        # It checks the service (and asks before deleting its clone), removes its container while the
        # stack still has it, drops it from workspace.yml, renders the stack again and, with +--delete+,
        # deletes the clone. The checks and the question come first; the lock is held from the container to the clone.
        class Remove < Base
          include Interactors::Concerns::HoldsWorkspaceLock

          PLAN = Steps::Workspace::PlanRemoval
          REMOVE = [
            Steps::Stack::RemoveService,
            Steps::Workspace::DropRepository,
            Steps::Stack::Refresh,
            Steps::Repositories::DeleteClone,
          ].freeze

          def call
            PLAN.call!(context)
            holding_workspace(claims) { REMOVE.each { |step| step.call!(context) } }
          end

          private

          def claims
            service = context.service
            options[:delete] ? workspace_claims.change(service) : workspace_claims.change_without_clone(service)
          end
        end
      end
    end
  end
end
