# frozen_string_literal: true

require_relative "init_step"
require_relative "../compose_resolver"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../../pipeline/runtime/engine"

module Aethor
  module Workspace
    module Apps
      module InitSteps
        # Builds and starts containers for a repo's Compose target.
        #
        # Project-local compose files still get a full build/up. Platform-stack apps
        # (Dockerfile.dev → generated service in platform.compose.yml) only build/up
        # that service alias — SoftStart / aethor up owns the full stack.
        class Containers < InitStep
          class << self
            # @return [Symbol]
            def id
              :containers
            end

            # @param path [String]
            # @param repo [Aethor::Config::Entries::Repository, nil]
            # @return [Boolean]
            def applicable?(path, repo: nil)
              repo && ComposeResolver.resolvable?(path: path, repo: repo)
            end

            # @param context [Aethor::Workspace::Apps::Context]
            # @return [Symbol]
            def call(context)
              result = ComposeResolver.resolve(context)
              return :skipped unless provisionable?(context, result)

              provision(result) ? :ok : :failed
            end

            private

            # @param context [Aethor::Workspace::Apps::Context]
            # @param result [ComposeResolver::Result, nil]
            # @return [Boolean]
            def provisionable?(context, result)
              result &&
                Pipeline::Runtime::PlatformStack.available? &&
                !ComposeResolver.skip_after_soft_start?(context, result.file)
            end

            # @param result [ComposeResolver::Result]
            # @return [Boolean]
            def provision(result)
              compose_file = result.file
              return provision_app_service(result) if ComposeResolver.platform_stack_compose?(compose_file)

              provision_project_compose(compose_file)
            end

            # Build/up only the generated workspace app service (not the whole platform).
            # @param result [ComposeResolver::Result]
            # @return [Boolean]
            def provision_app_service(result)
              services = [result.service]
              %i[build up].all? do |action|
                Pipeline::Runtime::Engine.execute_defaults(
                  action:,
                  artifact_path: result.file,
                  services:,
                ).success
              end
            end

            # @param compose_file [String]
            # @return [Boolean]
            def provision_project_compose(compose_file)
              %i[build up].all? do |action|
                Pipeline::Runtime::Engine.execute_defaults(action:, artifact_path: compose_file).success
              end
            end
          end
        end
      end
    end
  end
end
