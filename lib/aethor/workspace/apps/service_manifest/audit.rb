# frozen_string_literal: true

require_relative "../../repositories/repository_catalog"
require_relative "../detector"
require_relative "../service_manifest"
require_relative "api_check"
require_relative "../../../pipeline/pack/local_source"
require_relative "../../../pipeline/product_root"

module Aethor
  module Workspace
    module Apps
      module ServiceManifest
        # Audits the `aethor.yml` of the present Rails clones: whether the schema accepts it, whether its
        # `spec.api` matches the OpenAPI documents of the service, and whether what it `requires` is a module
        # of the workspace. A clone with no `aethor.yml` is left out of the report: the file is never required.
        class Audit
          Problem = ApiCheck::Problem
          FILE = ServiceManifest::FILE

          # The problems of one clone's manifest.
          RepoResult = Data.define(:repo_alias, :path, :problems)

          # Every audited clone.
          Report = Data.define(:repos) do
            # @return [Array<RepoResult>]
            def with_problems
              repos.reject { |repo| repo.problems.empty? }
            end

            # @return [Boolean]
            def clean?
              with_problems.empty?
            end
          end

          class << self
            # @param modules [Array<String>, nil] the modules of the workspace; +nil+ skips the check of `requires`
            # @param repositories [Array]
            # @return [Report]
            def audit(modules: nil, repositories: Repositories::RepositoryCatalog.present_entries)
              Report.new(repos: repositories.filter_map { |repo| classify(repo, modules) })
            end

            # @param path [String]
            # @param modules [Array<String>, nil]
            # @param repo_alias [String] the key of the service in `workspace.yml`, which `metadata.name` must be
            # @return [Array<Problem>] none when there is no `aethor.yml`
            def problems_for(path, repo_alias:, modules: nil)
              manifest = ServiceManifest.read(path)
              return [] unless manifest.present

              found = reported(manifest)
              return found unless manifest.valid?

              found + checked(path, manifest.settings, modules) + named(manifest, repo_alias)
            end

            private

            # @return [Array<Problem>] what the file itself gets wrong: errors, and keys to ignore
            def reported(manifest)
              manifest.errors.map { |error| Problem.new(:invalid, error) } +
                manifest.warnings.map { |warning| Problem.new(:unknown_key, warning) }
            end

            def classify(repo, modules)
              path = repo.absolute_path
              return unless repo.present? && Detector.detect(path) == Detector::RAILS
              return unless File.file?(File.join(path, FILE))

              repo_alias = repo.name
              RepoResult.new(repo_alias:, path:, problems: problems_for(path, modules:, repo_alias:))
            end

            # @return [Array<Problem>] `metadata.name` when it is not the alias the workspace gives the service
            def named(manifest, repo_alias)
              [manifest.settings.identity.name].reject { |name| name == repo_alias }.map do |name|
                Problem.new(:name_mismatch, name)
              end
            end

            def checked(path, settings, modules)
              unknown = modules ? settings.requires - modules : []
              ApiCheck.new(path, settings).problems +
                unknown.map { |name| Problem.new(:unknown_requirement, name) } +
                engine_problems(settings.database)
            end

            # The database engine a service names when it is not the one of the workspace's contract.
            def engine_problems(engine)
              expected = Pipeline::Pack::LocalSource.contract_engine(:database, Pipeline::ProductRoot.current)
              return [] if [expected, engine].any?(&:nil?) || [expected, "none"].include?(engine)

              [Problem.new(:database_engine, "#{engine} (the workspace's contract is #{expected})")]
            end
          end
        end
      end
    end
  end
end
