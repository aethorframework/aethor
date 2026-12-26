# frozen_string_literal: true

require_relative "../../repositories/repository_catalog"
require_relative "../detector"
require_relative "../service_manifest"
require_relative "../service_manifest/app_files"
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
              id: :build_file,
              relative_path: Pipeline::Rendering::WorkspaceApps::Schema::BUILD_FILE,
              label: Pipeline::Rendering::WorkspaceApps::Schema::BUILD_FILE,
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
          # +legacy+ lists the names of an earlier release it still uses ({ServiceManifest::AppFiles#legacy}).
          RepoResult = Data.define(:repo_alias, :path, :ready, :missing, :advisories, :legacy) do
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

            # @return [Array<RepoResult>] those that still use the names of an earlier release
            def repos_with_legacy
              repos.reject { |repo| repo.legacy.empty? }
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
              files = ServiceManifest::AppFiles.read(path)
              missing = requirements_for(files).reject { |req| File.file?(File.join(path, req.relative_path)) }
              RepoResult.new(
                repo_alias: alias_name,
                path: path,
                ready: missing.empty?,
                missing: missing,
                advisories: detect_advisories(path) + ambiguity_advisories(files),
                legacy: files.legacy,
              )
            end

            # The requirements of a service: the development image is the one of its checkout
            # ({ServiceManifest::AppFiles}).
            #
            # @param files [ServiceManifest::AppFiles]
            # @return [Array<Requirement>]
            def requirements_for(files)
              name = files.build_file
              REQUIREMENTS.map { |req| req.id == :build_file ? req.with(relative_path: name, label: name) : req }
            end

            # @param files [ServiceManifest::AppFiles]
            # @return [Array<Advisory>] the development images aethor chose between, when there are several
            def ambiguity_advisories(files)
              found = files.ambiguous
              return [] if found.empty?

              label = "#{found.join(', ')}: builds #{found.first}; name one in spec.build.file of aethor.yml"
              [Advisory.new(id: :several_build_files, label:)]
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
