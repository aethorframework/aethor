# frozen_string_literal: true

require_relative "../../base"
require_relative "init"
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
        # microservice is scaffolded ({Steps::Apps::New}).
        class Add < Base
          def call
            return Steps::Apps::New.call!(context) unless context.existing

            Steps::Workspace::AppendRepository.call!(context)
            Init.call!(context)
          end
        end
      end
    end
  end
end
