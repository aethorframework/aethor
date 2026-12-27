# frozen_string_literal: true

require_relative "../../../config/pack_sources"
require_relative "../../../workspace/apps/contract/contract"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Warns when present Rails workspace clones miss the Aethor container contract.
        class WorkspaceApps
          SCOPE = "pipeline.doctor.checks.workspace_apps"

          class << self
            # @return [Symbol]
            def id
              :workspace_apps
            end

            # @return [Symbol]
            def section = :services

            # @return [Finding]
            def call
              report = ::Aethor::Workspace::Apps::Contract::Contract.audit
              return ok_finding(report) if clean?(report)

              Base.warning(id, summary_message(report), resolution_steps(report), details: detail_lines(report))
            end

            private

            def clean?(report)
              report.all_ready? && report.repos_with_advisories.empty? && report.repos_with_legacy.empty?
            end

            def ok_finding(report)
              Base.ok(id, ok_message(report), note: note(report.ready_repos.map(&:repo_alias)))
            end

            # @param names [Array<String>] the services ready on this machine
            # @return [String, nil] them, then the ones this machine leaves out
            def note(names)
              left_out = ::Aethor::Config::PackSources.declared_skipped_services
              parts = []
              parts << names.join(", ") unless names.empty?
              parts << I18n.t("#{SCOPE}.skipped", names: left_out.join(", ")) if left_out.any?
              parts.join("; ") unless parts.empty?
            end

            # @return [Array<String>] one line per service that misses something or has an advisory
            def detail_lines(report)
              report.incomplete_repos.map { |repo| repo_detail(repo) } +
                report.repos_with_advisories.map { |repo| advisory_detail(repo) }
            end

            # @param report [::Aethor::Workspace::Apps::Contract::Contract::Report]
            # @return [String]
            def ok_message(report)
              return I18n.t("#{SCOPE}.ok_none") if report.repos.empty?

              I18n.t("#{SCOPE}.ok", count: report.ready_repos.size)
            end

            # @param report [::Aethor::Workspace::Apps::Contract::Contract::Report]
            # @return [String]
            def summary_message(report)
              [
                summary(:incomplete, report.incomplete_repos) { |repo| repo_detail(repo) },
                summary(:advisories, report.repos_with_advisories) { |repo| advisory_detail(repo) },
                summary(:legacy, report.repos_with_legacy) { |repo| "#{repo.repo_alias} (#{repo.legacy.join(', ')})" },
              ].compact.join(" ")
            end

            # @param key [Symbol] the message
            # @param repos [Array<::Aethor::Workspace::Apps::Contract::Contract::RepoResult>]
            # @return [String, nil] nil without repositories
            def summary(key, repos, &detail)
              I18n.t("#{SCOPE}.#{key}", details: repos.map(&detail).join("; ")) unless repos.empty?
            end

            # @param repo [::Aethor::Workspace::Apps::Contract::Contract::RepoResult]
            # @return [String]
            def repo_detail(repo)
              I18n.t("#{SCOPE}.repo_missing", alias: repo.repo_alias, missing: repo.missing_labels)
            end

            # @param repo [::Aethor::Workspace::Apps::Contract::Contract::RepoResult]
            # @return [String]
            def advisory_detail(repo)
              I18n.t("#{SCOPE}.repo_advisory", alias: repo.repo_alias, advisories: repo.advisory_labels)
            end

            # @param report [::Aethor::Workspace::Apps::Contract::Contract::Report]
            # @return [Array<String>]
            def resolution_steps(report)
              [
                *(I18n.t("#{SCOPE}.skill_resolution") unless report.all_ready?),
                *report.repos_with_advisories.map { |repo| advisory_resolution(repo) },
                *(I18n.t("#{SCOPE}.legacy_resolution") if report.repos_with_legacy.any?),
              ]
            end

            # @param repo [::Aethor::Workspace::Apps::Contract::Contract::RepoResult]
            # @return [String]
            def advisory_resolution(repo)
              I18n.t(
                "#{SCOPE}.repo_advisory_resolution",
                alias: repo.repo_alias,
                advisories: repo.advisory_labels,
              )
            end
          end
        end
      end
    end
  end
end
