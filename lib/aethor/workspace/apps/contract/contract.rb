# frozen_string_literal: true

require_relative "../../repositories/repository_catalog"
require_relative "../detector"
require_relative "../service_manifest"
require_relative "../../../pipeline/rendering/workspace_apps/schema"

module Aethor
  module Workspace
    module Apps
      module Contract
        # Audits present Rails workspace clones against the Aethor local container contract.
        class Contract
          # Required on-disk artifact for a dockerized Rails workspace app.
          Requirement = Data.define(:id, :relative_path, :label)

          REQUIREMENTS = [
            Requirement.new(
              id: :dockerfile_dev,
              relative_path: Pipeline::Rendering::WorkspaceApps::Schema::DOCKERFILE_DEV,
              label: "Dockerfile.dev",
            ),
            Requirement.new(
              id: :docker_entrypoint_dev,
              relative_path: "bin/docker-entrypoint.dev",
              label: "bin/docker-entrypoint.dev",
            ),
            Requirement.new(
              id: :ruby_version,
              relative_path: ".ruby-version",
              label: ".ruby-version",
            ),
            Requirement.new(
              id: :database_yml,
              relative_path: "config/database.yml",
              label: "config/database.yml",
            ),
          ].freeze

          # Non-blocking recommendation surfaced alongside a satisfied contract.
          Advisory = Data.define(:id, :label)

          DATABASE_LOCALHOST_ADVISORY = Advisory.new(
            id: :database_localhost_host,
            label: "config/database.yml sets host: localhost (prefer DATABASE_URL for containers)",
          )

          # Per-repo audit outcome with missing requirements and advisories.
          RepoResult = Data.define(:repo_alias, :path, :ready, :missing, :advisories) do
            # @return [Boolean]
            def ready?
              ready
            end

            # @return [String]
            def missing_labels
              missing.map(&:label).join(", ")
            end

            # @return [String]
            def advisory_labels
              advisories.map(&:label).join("; ")
            end
          end

          # Aggregate audit report across present Rails workspace repositories.
          Report = Data.define(:repos) do
            # @return [Array<RepoResult>]
            def ready_repos
              repos.select(&:ready?)
            end

            # @return [Array<RepoResult>]
            def incomplete_repos
              repos.reject(&:ready?)
            end

            # @return [Array<RepoResult>]
            def repos_with_advisories
              repos.select { |repo| repo.advisories.any? }
            end

            # @return [Boolean]
            def all_ready?
              incomplete_repos.empty?
            end
          end

          class << self
            # @param repositories [Array, nil] defaults to present workspace entries
            # @return [Report]
            def audit(repositories: ::Aethor::Workspace::Repositories::RepositoryCatalog.present_entries)
              Report.new(repos: repositories.filter_map { |repo| classify(repo) })
            end

            private

            # @param repo [#name, #absolute_path, #present?]
            # @return [RepoResult, nil]
            def classify(repo)
              path = repo.absolute_path
              return unless repo.present?
              unless ::Aethor::Workspace::Apps::Detector.detect(path) == ::Aethor::Workspace::Apps::Detector::RAILS
                return
              end

              audit_repo(repo.name, path)
            end

            # @param alias_name [String]
            # @param path [String]
            # @return [RepoResult]
            def audit_repo(alias_name, path)
              missing = requirements_for(path).reject { |req| File.file?(File.join(path, req.relative_path)) }
              advisories = detect_advisories(path)
              RepoResult.new(
                repo_alias: alias_name,
                path: path,
                ready: missing.empty?,
                missing: missing,
                advisories: advisories,
              )
            end

            # The requirements of a service: the development Dockerfile is the one its `aethor.yml` names.
            #
            # @param path [String]
            # @return [Array<Requirement>]
            def requirements_for(path)
              dockerfile = ServiceManifest.read(path).settings.dockerfile
              REQUIREMENTS.map do |req|
                req.id == :dockerfile_dev ? req.with(relative_path: dockerfile, label: dockerfile) : req
              end
            end

            # @param path [String]
            # @return [Array<Advisory>]
            def detect_advisories(path)
              database_yml = File.join(path, "config/database.yml")
              return [] unless File.file?(database_yml)
              return [] unless File.read(database_yml).match?(/^\s*host:\s*localhost\s*$/m)

              [DATABASE_LOCALHOST_ADVISORY]
            end
          end
        end
      end
    end
  end
end
