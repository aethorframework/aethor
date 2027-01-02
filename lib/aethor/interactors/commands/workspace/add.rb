# frozen_string_literal: true

require_relative "../../base"
require_relative "init"
require_relative "../../concerns/holds_workspace_lock"
require_relative "../../steps/apps/new"
require_relative "../../steps/workspace/append_repository"

module Aethor
  module Interactors
    module Commands
      module Workspace
        # Adds a service to the workspace (`aethor add NAME | REMOTE`).
        #
        # An existing repository (+existing: true+) is recorded in workspace.yml,
        # then {Init} clones, renders and starts it. Otherwise a new Rails
        # microservice is scaffolded ({Steps::Apps::New}, which holds the workspace lock itself once the scaffold
        # has asked what it asks). Recording a repository and its init hold it together.
        class Add < Base
          include Interactors::Concerns::HoldsWorkspaceLock

          def call
            return Steps::Apps::New.call!(context) unless context.existing

            holding_workspace(workspace_claims.everything) do
              Steps::Workspace::AppendRepository.call!(context)
              Init.call!(context)
            end
          end
        end
      end
    end
  end
end
