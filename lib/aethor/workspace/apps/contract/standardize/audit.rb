# frozen_string_literal: true

require_relative "../../../repositories/repository_catalog"
require_relative "../../../skills/skills_source"
require_relative "../../detector"
require_relative "aethorify_init"

module Aethor
  module Workspace
    module Apps
      module Contract
        module Standardize
          # Audits present Rails clones against standardize artifacts: the skills symlink, which
          # aethor owns, and the adapters `aethorify init` would still apply, which `aethorify`
          # reports ({AethorifyInit}). Does not include the container contract.
          class Audit
            SKILLS_PATH = ".agents/skills"
            SKILLS_DOMAIN = :skills

            # One missing (or unsatisfied) standardize artifact.
            Requirement = Data.define(:domain, :relative_path, :kind, :target)

            # Per-repo audit outcome. +adapters+ are the labels `aethorify init` would still apply; +holds+ the
            # groups of files it leaves alone because the app changed some ({AethorifyInit::Hold});
            # +unchecked+ is nil, or why `aethorify` could not say (an {AethorifyInit::Unchecked}).
            RepoResult = Data.define(:repo_alias, :path, :missing, :adapters, :unchecked, :holds) do
              # @return [Boolean]
              def ready?
                missing.empty? && adapters.empty? && holds.empty?
              end

              # @return [Boolean] whether it lacks the skills link (`aethor sync` makes it)
              def unlinked?
                missing.any?
              end

              # @return [Boolean] whether `aethorify init` would still apply something
              def unapplied?
                adapters.any?
              end

              # @return [Array<String>] what is missing: the skills link and the adapter labels
              def missing_domains
                [*missing.map { |requirement| requirement.domain.to_s }, *adapters].uniq
              end
            end

            # Aggregate audit across present Rails workspace repositories.
            Report = Data.define(:repos) do
              # @return [Array<RepoResult>]
              def ready_repos
                repos.select(&:ready?)
              end

              # @return [Array<RepoResult>]
              def incomplete_repos
                repos.reject(&:ready?)
              end

              # @return [Boolean]
              def all_ready?
                incomplete_repos.empty?
              end

              # @return [Array<RepoResult>] the repositories `aethorify` could not be asked about
              def unchecked_repos
                repos.select(&:unchecked)
              end
            end

            class << self
              # @param repositories [Array, nil]
              # @return [Report]
              def audit(repositories: ::Aethor::Workspace::Repositories::RepositoryCatalog.present_entries)
                Report.new(repos: repositories.filter_map { |repo| classify(repo) })
              end

              # Audits one checkout path. Catalog membership and Rails detection are
              # the caller's job (doctor and tooling skip non-Rails checkouts).
              #
              # @param path [String]
              # @param repo_alias [String]
              # @return [RepoResult]
              def for_root(path, repo_alias:)
                missing = requirements.reject { |req| satisfied?(path, req) }
                answer = AethorifyInit.call(path)
                RepoResult.new(
                  repo_alias:,
                  path:,
                  missing:,
                  adapters: answer.adapters,
                  unchecked: answer.unchecked,
                  holds: answer.holds,
                )
              end

              # @return [Array<Requirement>] the skills link, only while skills are on
              def requirements
                source = ::Aethor::Workspace::Skills::SkillsSource.new
                source.enabled? ? [skills_requirement(source)] : []
              end

              private

              def skills_requirement(source)
                Requirement.new(
                  domain: SKILLS_DOMAIN,
                  relative_path: SKILLS_PATH,
                  kind: :symlink,
                  target: source.path,
                )
              end

              def classify(repo)
                path = repo.absolute_path
                return unless rails_clone?(repo, path)

                for_root(path, repo_alias: repo.name)
              end

              def rails_clone?(repo, path)
                repo.present? &&
                  ::Aethor::Workspace::Apps::Detector.detect(path) == ::Aethor::Workspace::Apps::Detector::RAILS
              end

              def satisfied?(root, requirement)
                path = File.join(root, requirement.relative_path)
                File.symlink?(path) && File.readlink(path) == requirement.target
              end
            end
          end
        end
      end
    end
  end
end
