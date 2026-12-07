# frozen_string_literal: true

require_relative "../../../workspace/apps/service_manifest/audit"
require_relative "../../resolution/engine"
require_relative "../next_step"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Warns when the `aethor.yml` of a present Rails workspace clone is invalid, has a `metadata.name`
        # other than the service's key in `workspace.yml`, names a module the workspace does not have, or
        # lists API versions that are not the OpenAPI documents the service has.
        # A clone with no `aethor.yml` is not checked: the file is optional.
        class WorkspaceManifest
          SCOPE = "pipeline.doctor.checks.workspace_manifest"
          AUDIT = ::Aethor::Workspace::Apps::ServiceManifest::Audit
          # The fix of each kind of problem; any other is an edit of the file.
          FIXES = {
            versions_drift: :api,
            openapi_not_listed: :api,
            duplicate_version: :api,
            name_mismatch: :name,
          }.freeze

          class << self
            # @return [Symbol]
            def id
              :workspace_manifest
            end

            # @return [Symbol]
            def section = :services

            # @return [Finding]
            def call
              report = AUDIT.audit(modules: workspace_modules)
              return Base.ok(id, ok_message(report)) if report.clean?

              problem_finding(report.with_problems)
            end

            private

            def problem_finding(repos)
              message = I18n.t("#{SCOPE}.incomplete", count: repos.size)
              fixes, lines = repos.map { |repo| [repo_fixes(repo), repo_lines(repo)] }.transpose.map(&:flatten)
              Base.warning(id, message, fixes, details: lines)
            end

            def ok_message(report)
              count = report.repos.size
              count.zero? ? I18n.t("#{SCOPE}.ok_none") : I18n.t("#{SCOPE}.ok", count:)
            end

            # @return [Array<String>, nil] the modules of the workspace; nil when it does not resolve (the
            #   resolution check says why), so `requires` is not checked
            def workspace_modules
              ::Aethor::Pipeline::Resolution::Engine.resolve_defaults.modules.map(&:to_s)
            rescue StandardError
              nil
            end

            # @return [Array<String>] one line per problem of the file
            def repo_lines(repo)
              repo.problems.map do |problem|
                I18n.t("#{SCOPE}.problem.#{problem.kind}", alias: repo.repo_alias, detail: problem.detail)
              end
            end

            # @return [Array<NextStep>] what fixes each problem: `aethorify init` for spec.api, an edit otherwise
            def repo_fixes(repo)
              name = repo.repo_alias
              repo.problems.map do |problem|
                key = FIXES.fetch(problem.kind, :edit)
                NextStep.new(
                  action: I18n.t("#{SCOPE}.fixes.#{key}.action", alias: name),
                  purpose: I18n.t("#{SCOPE}.fixes.#{key}.purpose", alias: name),
                )
              end
            end
          end
        end
      end
    end
  end
end
