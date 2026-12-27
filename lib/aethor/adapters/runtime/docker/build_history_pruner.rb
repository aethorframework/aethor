# frozen_string_literal: true

require "json"

require_relative "../../../workspace/apps/service_manifest/app_files"
require_relative "../../../support/process_runner"
require_relative "../../../workspace/repositories/repository_installer"
require_relative "../docker"

module Aethor
  module Adapters
    module Runtime
      class Docker
        # Removes Docker Buildx history records scoped to Aethor workspace apps.
        #
        # Collects IDs from per-repo +buildx history ls --local+ and from the active
        # builder list, keeping only records whose name matches a present Aethor repo
        # with +Dockerfile.dev+ (e.g. +cart/Dockerfile.dev+ from platform compose builds).
        class BuildHistoryPruner
          # Present workspace repo with a development Dockerfile (+Dockerfile.dev+ unless its `aethor.yml`
          # names another) used to match Buildx history names.
          ManagedRepo = Data.define(:alias_name, :basename, :path, :dockerfile_dev) do
            # @return [Array<String>]
            def history_names
              [alias_name, basename].uniq.map { |label| "#{label}/#{dockerfile_dev}" }
            end

            # @param name [String, nil]
            # @return [Boolean]
            def matches_history_name?(name)
              normalized = name.to_s.strip
              return false if normalized.empty?

              history_names.include?(normalized) ||
                normalized.end_with?("/#{basename}/#{dockerfile_dev}")
            end
          end

          HISTORY_ID_FORMAT = "{{.Ref}}"
          HISTORY_JSON_FORMAT = "json"

          class << self
            # @param runtime_name [String]
            # @return [Symbol] +:pruned+, +:skipped+, or +:failed+
            def prune(runtime_name:)
              ids = runtime_build_ids(runtime_name)
              return :skipped if ids.empty?

              Support::ProcessRunner.call(runtime_name, "buildx", "history", "rm", *ids) ? :pruned : :failed
            end

            private

            # @param runtime_name [String]
            # @return [Array<String>]
            def runtime_build_ids(runtime_name)
              ids = managed_repos.flat_map { |repo| local_build_ids(runtime_name, repo.path) }
              ids.concat(global_build_ids(runtime_name))
              ids.compact.uniq
            end

            # @return [Array<ManagedRepo>]
            def managed_repos
              Aethor::Workspace::Repositories::RepositoryInstaller.present_entries.filter_map do |entry|
                path = entry.absolute_path
                dockerfile = Aethor::Workspace::Apps::ServiceManifest::AppFiles.read(path).build_file
                next unless File.file?(File.join(path, dockerfile))

                ManagedRepo.new(
                  alias_name: entry.name,
                  basename: entry.directory_name,
                  path: path,
                  dockerfile_dev: dockerfile,
                )
              end
            end

            # @param runtime_name [String]
            # @param repo_path [String]
            # @return [Array<String>]
            def local_build_ids(runtime_name, repo_path)
              result = Support::ProcessRunner.capture(
                runtime_name,
                "buildx",
                "history",
                "ls",
                "--local",
                "--format",
                HISTORY_ID_FORMAT,
                chdir: repo_path,
              )
              return [] unless result.success

              result.stdout.lines.map(&:strip).reject(&:empty?)
            end

            # @param runtime_name [String]
            # @return [Array<String>]
            def global_build_ids(runtime_name)
              global_history_records(runtime_name).filter_map do |record|
                record_id(record) if runtime_history_record?(record)
              end
            end

            # @param runtime_name [String]
            # @return [Array<Hash>]
            def global_history_records(runtime_name)
              result = Support::ProcessRunner.capture(
                runtime_name,
                "buildx",
                "history",
                "ls",
                "--format",
                HISTORY_JSON_FORMAT,
              )
              return [] unless result.success

              parse_history_json(result.stdout)
            rescue JSON::ParserError
              []
            end

            # @param stdout [String]
            # @return [Array<Hash>]
            def parse_history_json(stdout)
              payload = JSON.parse(stdout)
              payload.is_a?(Array) ? payload : []
            end

            # @param record [Hash]
            # @return [String, nil]
            def record_id(record)
              record["ID"] || record["Ref"]
            end

            # @param record [Hash]
            # @return [Boolean]
            def runtime_history_record?(record)
              managed_repos.any? { |repo| repo.matches_history_name?(record["Name"]) }
            end
          end
        end
      end
    end
  end
end
