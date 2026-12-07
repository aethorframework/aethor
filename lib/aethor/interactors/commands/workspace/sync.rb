# frozen_string_literal: true

require_relative "../../base"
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
        class Sync < Base
          PULL = [
            Steps::Repositories::SyncRepos,
            Steps::Repositories::InitializeProjects,
            Steps::Repositories::LinkSkills,
          ].freeze
          FRESH = [
            Steps::Repositories::ConfirmFresh,
            Steps::Stack::SoftPurge,
            Steps::Repositories::RemoveRepos,
            Steps::Repositories::Setup,
            Steps::Repositories::LinkSkills,
          ].freeze

          def call
            context.prune_build_history = true if fresh?
            steps.each { |step| step.call!(context) }
          end

          private

          def fresh?
            options[:fresh]
          end

          def steps
            fresh? ? FRESH : PULL
          end
        end
      end
    end
  end
end
