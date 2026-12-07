# frozen_string_literal: true

require_relative "../../base"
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
        # deletes the clone.
        class Remove < Base
          include Interactor::Organizer

          organize Steps::Workspace::PlanRemoval,
            Steps::Stack::RemoveService,
            Steps::Workspace::DropRepository,
            Steps::Stack::Refresh,
            Steps::Repositories::DeleteClone
        end
      end
    end
  end
end
