# frozen_string_literal: true

require_relative "phase"
require_relative "../repositories/audit_workspace_repos"
require_relative "../repositories/clone_repos"
require_relative "../../../config/pack_sources"
require_relative "../../../workspace/repositories/repository_catalog"

module Aethor
  module Interactors
    module Steps
      module Init
        # The repositories of the services: the missing ones cloned, each checked against the container
        # contract. The line names the services on disk and the ones that could not be cloned.
        class Services < Phase
          SCOPE = "interactors.steps.init.services"

          flow Steps::Repositories::CloneRepos, Steps::Repositories::AuditWorkspaceRepos

          private

          def summary
            parts = [on_this_machine, skipped].compact
            parts.empty? ? translate(:none) : parts.join("; ")
          end

          # @return [String, nil] the services on disk and the ones that could not be cloned
          def on_this_machine
            return if declared.empty?

            present, missing = declared.partition(&:present?).map do |repos|
              repos.map(&:directory_name).join(", ")
            end
            on_disk(present, missing)
          end

          # @return [String, nil] the services this machine leaves out ({Pipeline::Pack::SkippedServices})
          def skipped
            translate(:skipped, names: skipped_names.join(", ")) unless skipped_names.empty?
          end

          def declared
            @_declared ||= Aethor::Workspace::Repositories::RepositoryCatalog.entries
          end

          def skipped_names
            @_skipped_names ||= Aethor::Config::PackSources.declared_skipped_services
          end

          def on_disk(present, missing)
            return present if missing.empty?

            translate(present.empty? ? :none_cloned : :partly_cloned, present:, missing:)
          end
        end
      end
    end
  end
end
