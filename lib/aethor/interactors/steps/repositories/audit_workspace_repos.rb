# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../workspace/apps/contract/contract"

module Aethor
  module Interactors
    module Steps
      module Repositories
        # Audits workspace Rails repos against the Aethor container contract after clone.
        #
        # Incomplete repos are announced only. Continue-vs-abort consent lives in the
        # Thor CLI (+aethor init+ consent band).
        class AuditWorkspaceRepos < Base
          SCOPE = "interactors.steps.repositories.audit_workspace_repos"

          def call
            report = Aethor::Workspace::Apps::Contract::Contract.audit
            incomplete = report.incomplete_repos
            context.incomplete_repo_aliases = incomplete.map(&:repo_alias)
            context.service_names = report.repos.map(&:repo_alias)
            announce_report(report, incomplete)
          end

          private

          def announce_report(report, incomplete)
            announce_ready(report.ready_repos)
            announce_incomplete(incomplete)
            announce_advisories(report.repos.select { |repo| repo.ready? && repo.advisories.any? })
          end

          # @param repos [Array<Aethor::Workspace::Apps::Contract::Contract::RepoResult>]
          def announce_ready(repos)
            repos.each do |repo|
              say_status(:ok, translate(:ready, alias: repo.repo_alias), :green)
            end
          end

          # @param repos [Array<Aethor::Workspace::Apps::Contract::Contract::RepoResult>]
          def announce_incomplete(repos)
            repos.each do |repo|
              say_status(
                :warn,
                translate(:incomplete, alias: repo.repo_alias, missing: repo.missing_labels),
                :yellow,
              )
            end
          end

          # @param repos [Array<Aethor::Workspace::Apps::Contract::Contract::RepoResult>]
          def announce_advisories(repos)
            repos.each do |repo|
              say_status(
                :warn,
                translate(:advisory, alias: repo.repo_alias, advisories: repo.advisory_labels),
                :yellow,
              )
            end
          end
        end
      end
    end
  end
end
