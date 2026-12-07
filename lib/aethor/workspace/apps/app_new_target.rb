# frozen_string_literal: true

require_relative "../../config/entries/repository"
require_relative "../../pipeline/pack/workspace/schema"
require_relative "contract/standardize/aethorify_new"
require_relative "../repositories/repository_catalog"

module Aethor
  module Workspace
    module Apps
      # Resolves dest path and clone remote for `aethor add NAME` (checkout does not exist yet).
      class AppNewTarget
        ALIAS = /\A[a-z][a-z0-9]{1,31}\z/

        # Alias and clone remote for one create.
        Candidate = Data.define(:app_alias, :remote)

        # Resolved create target used by `aethor add NAME` (CLI + organizer).
        Target = Data.define(:app_alias, :remote, :dest) do
          # @return [Hash]
          def pipeline_context
            {
              dest:,
              remote:,
              app_alias:,
              service: app_alias,
              app_root: dest,
            }
          end

          # @return [String]
          def aethorify_argv
            Workspace::Apps::Contract::Standardize::AethorifyNew.argv(dest).join(" ")
          end

          # @return [String]
          def yaml_snippet
            [
              "  #{app_alias}:",
              "    repository:",
              "      remote: #{remote}",
              "      branch: #{Pipeline::Pack::Workspace::Schema::DEFAULT_BRANCH}",
            ].join("\n")
          end
        end

        class << self
          # @param app_alias [String]
          # @param remote [String, nil]
          # @return [Array(Symbol, Target), Symbol] +[:ok, target]+ or an error symbol
          def resolve(app_alias:, remote: nil)
            return :invalid_alias unless app_alias.to_s.match?(ALIAS)

            candidate = candidate_for(app_alias, remote)
            return candidate unless candidate.is_a?(Candidate)

            finish(candidate)
          end

          private

          def candidate_for(app_alias, remote)
            stripped = remote.to_s.strip
            return default_candidate(app_alias) if stripped.empty?
            return :invalid_remote unless Config::Entries::Repository.valid_remote?(stripped)

            Candidate.new(app_alias:, remote: stripped)
          end

          def default_candidate(app_alias)
            built = default_remote(app_alias)
            return :missing_namespace unless built

            Candidate.new(app_alias:, remote: built)
          end

          def finish(candidate)
            return :alias_taken if taken?(candidate.app_alias)

            dest = dest_for(candidate)
            return :dest_exists if File.exist?(dest)

            [:ok, target_for(candidate, dest)]
          end

          def default_remote(app_alias)
            parts = Config::Entries::Repository.parse_remote(
              Workspace::Repositories::RepositoryCatalog.entries.first&.remote,
            )
            return unless parts

            "#{parts.user}@#{parts.host}:#{parts.namespace}/#{app_alias}.git"
          end

          def taken?(app_alias)
            Workspace::Repositories::RepositoryCatalog.entries.any? do |entry|
              entry.name == app_alias
            end
          end

          def dest_for(candidate)
            Config::Entries::Repository.new(alias: candidate.app_alias, remote: candidate.remote).absolute_path
          end

          def target_for(candidate, dest)
            Target.new(app_alias: candidate.app_alias, remote: candidate.remote, dest:)
          end
        end
      end
    end
  end
end
