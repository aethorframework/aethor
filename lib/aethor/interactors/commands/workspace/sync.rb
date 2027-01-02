# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/holds_workspace_lock"
require_relative "../../steps/repositories/confirm_fresh"
require_relative "../../steps/repositories/initialize_projects"
require_relative "../../steps/repositories/link_skills"
require_relative "../../steps/repositories/remove_repos"
require_relative "../../steps/repositories/setup"
require_relative "../../steps/repositories/sync_repos"
require_relative "../../steps/stack/soft_purge"

module Aethor
  module Interactors
    module Commands
      module Workspace
        # Pulls the services and initializes their projects again (`aethor sync`).
        #
        # With +--fresh+ it asks first ({Steps::Repositories::ConfirmFresh}), then purges the stack of the
        # workspace (named volumes stay), deletes the clones, clones and initializes them again. Either
        # way it links the agent skills. The active profile and +aethor.lock+ are not touched.
        #
        # It holds the workspace lock while it pulls, purges and clones, and the question of +--fresh+ is asked before
        # it takes it.
        class Sync < Base
          include Interactors::Concerns::HoldsWorkspaceLock

          PULL = [
            Steps::Repositories::SyncRepos,
            Steps::Repositories::InitializeProjects,
            Steps::Repositories::LinkSkills,
          ].freeze
          REPLACE = [
            Steps::Stack::SoftPurge,
            Steps::Repositories::RemoveRepos,
            Steps::Repositories::Setup,
            Steps::Repositories::LinkSkills,
          ].freeze
          FRESH = [Steps::Repositories::ConfirmFresh, *REPLACE].freeze

          def call = fresh? ? replace : pull

          private

          def pull = holding_workspace(workspace_claims.pull) { call_steps(PULL) }

          def replace
            context.prune_build_history = true
            Steps::Repositories::ConfirmFresh.call!(context)
            holding_workspace(workspace_claims.fresh) { call_steps(REPLACE) }
          end

          def fresh?
            options[:fresh]
          end

          def call_steps(steps)
            steps.each { |step| step.call!(context) }
          end
        end
      end
    end
  end
end
