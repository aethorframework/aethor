# frozen_string_literal: true

require_relative "init_step"
require_relative "../compose_resolver"
require_relative "../manifest"
require_relative "../ruby_version"
require_relative "../../../support/command_check"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../../pipeline/runtime/engine"
require_relative "../../../config/runtime_manager"
require_relative "../../../support/process_runner"

module Aethor
  module Workspace
    module Apps
      module InitSteps
        # Prepares the Rails app: compose exec when dockerized, else host setup/db:prepare.
        #
        # Platform-stack apps (+Dockerfile.dev+) use +docker-entrypoint.dev+ to run +db:prepare+
        # before the Rails server. After SoftStart during +aethor init+, in-container +db:prepare+
        # is skipped here to avoid racing the entrypoint. +aethor sync+ still execs when needed.
        class AppBoot < InitStep
          DB_COMMAND = %w[bin/rails db:prepare].freeze
          SETUP_SCRIPT = File.join("bin", "setup").freeze
          SETUP_COMMAND = [SETUP_SCRIPT, "--skip-server"].freeze

          class << self
            # @return [Symbol]
            def id
              :app_boot
            end

            # @param path [String]
            # @param repo [Object, nil]
            # @return [Boolean]
            def applicable?(path, **)
              setup_script?(path) ||
                File.file?(File.join(path, "config", "database.yml")) ||
                File.file?(File.join(path, "bin", "rails"))
            end

            # @param context [Aethor::Workspace::Apps::Context]
            # @return [Symbol]
            def call(context)
              boot_outcome(context) || :skipped
            end

            private

            # @param context [Aethor::Workspace::Apps::Context]
            # @return [Symbol, nil]
            def boot_outcome(context)
              result = ComposeResolver.resolve(context)
              return boot_in_container(result, context) if result

              host_boot_outcome(context.path)
            end

            # @param path [String]
            # @return [Symbol, nil]
            def host_boot_outcome(path)
              return run_setup(path) if use_setup_script?(path)
              return boot_on_host(path) if host_bootable?

              nil
            end

            def use_setup_script?(path)
              !Manifest.exist?(path) && setup_script?(path)
            end

            def setup_script?(path)
              File.file?(File.join(path, SETUP_SCRIPT))
            end

            def run_setup(path)
              # Soft-skip: host bin/setup runs db:prepare; defer until the platform database is up.
              with_running_stack { run_command(SETUP_COMMAND, path) ? :ok : :failed }
            end

            # @param result [ComposeResolver::Result]
            # @param context [Aethor::Workspace::Apps::Context]
            def boot_in_container(result, context)
              return :skipped unless container_bootable?(context, result)

              compose_file = result.file
              with_running_stack do
                # The entrypoint runs db:prepare while the container starts; a second db:prepare
                # at the same time fails creating the database, so wait until it is healthy.
                Pipeline::Runtime::Engine.exec_request(
                  Pipeline::Runtime::ExecRequest.new(
                    artifact_path: compose_file,
                    service: result.service,
                    command: DB_COMMAND,
                    wait: :healthy,
                  ),
                ).success ? :ok : :failed
              end
            end

            # @param context [Aethor::Workspace::Apps::Context]
            # @param result [ComposeResolver::Result]
            # @return [Boolean]
            def container_bootable?(context, result)
              Pipeline::Runtime::PlatformStack.available? &&
                !ComposeResolver.skip_after_soft_start?(context, result.file)
            end

            def boot_on_host(path)
              # Soft-skip: host db:prepare needs platform DB published by aethor up.
              with_running_stack { run_command(DB_COMMAND, path) ? :ok : :failed }
            end

            # Soft-skip when SoftStart / aethor up has not brought the stack up yet.
            def with_running_stack
              return :skipped unless Pipeline::Runtime::PlatformStack.running?

              yield
            end

            def run_command(parts, path)
              if Config::RuntimeManager.available?
                Config::RuntimeManager.exec(*parts, chdir: path, tools: RubyVersion.tool_specs(path))
              else
                Support::ProcessRunner.call(*host_command(parts), chdir: path)
              end
            end

            def host_command(parts)
              parts == DB_COMMAND ? ["bundle", "exec", *parts] : parts
            end

            def host_bootable?
              Config::RuntimeManager.available? ||
                Aethor::Support::CommandCheck.new("rails").passes? ||
                Aethor::Support::CommandCheck.new("bundle").passes?
            end
          end
        end
      end
    end
  end
end
