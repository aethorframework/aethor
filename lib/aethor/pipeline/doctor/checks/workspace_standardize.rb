# frozen_string_literal: true

require_relative "../../../workspace/apps/contract/standardize/audit"
require_relative "../next_step"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Warns when present Rails clones miss standardize artifacts: the skills link, what
        # `aethorify init` would still apply and the files it leaves as they are because the app changed
        # some of them (an old template that never updates), which `aethorify` itself reports. Without a usable
        # `aethorify` the second part is skipped with a hint, never counted as a gap. Container
        # contract stays on WorkspaceApps.
        class WorkspaceStandardize
          SCOPE = "pipeline.doctor.checks.workspace_standardize"

          class << self
            # @return [Symbol]
            def id
              :workspace_standardize
            end

            # @return [Symbol]
            def section = :services

            # @return [Finding]
            def call
              report = ::Aethor::Workspace::Apps::Contract::Standardize::Audit.audit
              return ok_finding(report) if report.all_ready?

              message = I18n.t("#{SCOPE}.incomplete", count: report.incomplete_repos.size)
              Base.warning(id, message, resolution_steps(report), details: detail_lines(report))
            end

            private

            def ok_finding(report)
              message = if report.repos.empty?
                I18n.t("#{SCOPE}.ok_none")
              else
                I18n.t("#{SCOPE}.ok", count: report.ready_repos.size)
              end
              Base.ok(id, [message, unchecked_hint(report)].compact.join(". "))
            end

            # @return [String, nil] why `aethorify` could not be asked, said once for the first clone
            def unchecked_hint(report)
              repo = report.unchecked_repos.first
              return unless repo

              unchecked = repo.unchecked
              I18n.t(
                "#{SCOPE}.unchecked.#{unchecked.reason}",
                alias: repo.repo_alias,
                detail: unchecked.detail.to_s,
              )
            end

            # @return [Array<String>] one line per service that lacks something, and why aethorify was not asked
            def detail_lines(report)
              hint = unchecked_hint(report)
              lines = report.incomplete_repos.flat_map { |repo| repo_lines(repo) }
              hint ? lines + [hint] : lines
            end

            # @return [Array<String>] what a service lacks, then each group of files `aethorify init` leaves alone
            def repo_lines(repo)
              gaps = repo.missing_domains
              lines = if gaps.empty?
                []
              else
                [I18n.t("#{SCOPE}.repo_gaps", alias: repo.repo_alias, domains: format_domain_list(gaps))]
              end
              lines + repo.holds.map { |hold| hold_line(repo, hold) }
            end

            def hold_line(repo, hold)
              I18n.t(
                "#{SCOPE}.repo_hold",
                alias: repo.repo_alias,
                paths: format_domain_list(hold.paths),
                changed: format_domain_list(hold.changed),
              )
            end

            # One `aethor sync` for the services that miss the skills link, one `aethorify init` per service
            # that misses what it writes, and for each group of files it leaves alone, the way to take the
            # current templates.
            def resolution_steps(report)
              repos = report.incomplete_repos
              [*sync_steps(repos), *repos.select(&:unapplied?).map { |repo| init_step(repo) }, *hold_steps(repos)]
            end

            def sync_steps(repos)
              unlinked = repos.select(&:unlinked?).map(&:repo_alias)
              return [] if unlinked.empty?

              [
                NextStep.new(
                  action: I18n.t("#{SCOPE}.sync.action"),
                  purpose: I18n.t("#{SCOPE}.sync.purpose", aliases: unlinked.join(", ")),
                ),
              ]
            end

            def hold_steps(repos)
              repos.flat_map { |repo| repo_hold_steps(repo) }
            end

            def repo_hold_steps(repo)
              repo.holds.map { |hold| hold_step(repo, hold) }
            end

            def hold_step(repo, hold)
              NextStep.new(
                action: I18n.t("#{SCOPE}.hold.action", alias: repo.repo_alias, paths: format_domain_list(hold.paths)),
                purpose: I18n.t("#{SCOPE}.hold.purpose", changed: format_domain_list(hold.changed)),
              )
            end

            def init_step(repo)
              NextStep.new(
                action: I18n.t("#{SCOPE}.init.action", alias: repo.repo_alias),
                purpose: I18n.t("#{SCOPE}.init.purpose", adapters: format_domain_list(repo.adapters)),
              )
            end

            def format_domain_list(domains)
              labels = domains.map(&:to_s)
              case labels.size
              when 1 then labels.first
              when 2 then labels.join(" and ")
              else "#{labels[0..-2].join(", ")}, and #{labels.last}"
              end
            end
          end
        end
      end
    end
  end
end
