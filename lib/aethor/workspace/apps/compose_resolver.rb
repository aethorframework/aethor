# frozen_string_literal: true

require_relative "init_steps/init_step"
require_relative "../repositories/repository_installer"
require_relative "service_manifest/app_files"
require_relative "../../pipeline/runtime/platform_stack"

module Aethor
  module Workspace
    module Apps
      # Locates a compose file for a repository (project-local or aethor stack): the first of the Compose file
      # names the runtime reads ({Pipeline::Runtime::HostHooks#compose_files}).
      class ComposeResolver
        # Compose file path and target service name for container operations.
        Result = Struct.new(:file, :service, keyword_init: true)

        class << self
          # @param context [Aethor::Workspace::Apps::Context]
          # @return [Aethor::Workspace::Apps::ComposeResolver::Result, nil]
          def resolve(context)
            new(context).resolve
          end

          # @param path [String]
          # @param repo [Aethor::Config::Entries::Repository]
          # @return [Boolean]
          def resolvable?(path:, repo:)
            resolve(Context.new(repo: repo, path: path, project_type: :unknown)).is_a?(Result)
          end

          # First project-local compose filename present under +path+, if any.
          #
          # @param path [String]
          # @return [String, nil]
          def project_local_file(path)
            Pipeline::Runtime::PlatformStack
              .runtime_adapter
              .compose_files
              .map { |name| File.join(path, name) }
              .find { |candidate| File.file?(candidate) }
          end

          # Project-local compose files for purge, excluding the platform stack file.
          #
          # @param repo_paths [Array<String>]
          # @param platform_compose [String]
          # @return [Array<String>]
          def purgeable_local_files(repo_paths, platform_compose:)
            platform = File.expand_path(platform_compose)
            repo_paths
              .filter_map { |path| project_local_file(path) }
              .reject { |file| File.expand_path(file) == platform }
          end

          # @param compose_file [String]
          # @return [Boolean]
          def platform_stack_compose?(compose_file)
            File.expand_path(compose_file) == File.expand_path(Workspace::Repositories::RepositoryInstaller.compose_file)
          end

          # After SoftStart, platform-stack apps are already built and their start script ({ServiceManifest::AppFiles#entrypoint})
          # runs +db:prepare+ on server boot — skip redundant per-repo compose steps during init.
          #
          # @param context [Aethor::Workspace::Apps::Context]
          # @param compose_file [String]
          # @return [Boolean]
          def skip_after_soft_start?(context, compose_file)
            context.skip_platform_containers == true && platform_stack_compose?(compose_file)
          end
        end

        # @param context [Aethor::Workspace::Apps::Context]
        def initialize(context)
          @context = context
        end

        # @return [Aethor::Workspace::Apps::ComposeResolver::Result, nil]
        def resolve
          project_result || stack_result
        end

        private

        attr_reader :context

        def project_result
          file = self.class.project_local_file(context.path)
          return unless file

          Result.new(file: file, service: context.repo.name)
        end

        def stack_result
          return unless build_file?

          compose_file = Workspace::Repositories::RepositoryInstaller.compose_file
          return unless File.file?(compose_file)

          Result.new(file: compose_file, service: context.repo.name)
        end

        # Platform-generated app services require the development image (local Aethor contract).
        def build_file?
          path = context.path
          File.file?(File.join(path, ServiceManifest::AppFiles.read(path).build_file))
        end
      end
    end
  end
end
