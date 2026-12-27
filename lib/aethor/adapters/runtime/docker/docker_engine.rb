# frozen_string_literal: true

require_relative "engine"
require_relative "../../../pipeline/runtime/engine_result"
require_relative "../../../pipeline/runtime/errors"
require_relative "../../../support/host_os"
require_relative "../../../support/process_runner"
require_relative "../../../host/tool_installer"

module Aethor
  module Adapters
    module Runtime
      class Docker
        # Installs Docker engine packages from the OS-scoped toolchain and optionally
        # starts the provisioned engine (Desktop on macOS, systemd on Linux).
        class DockerEngine
          SCOPE = "adapters.runtime.docker.docker_engine"
          ENGINE_TOOL_NAMES = %w[docker docker-compose-plugin].freeze
          DESKTOP_APP = "Docker"
          POLL_INTERVAL_SECONDS = 2
          POLL_TIMEOUT_SECONDS = 90

          class << self
            # @param start [Boolean] (required) when true, attempt provider start after packages
            # @return [Pipeline::Runtime::EngineResult]
            def ensure_engine(start:)
              Ensure.new(start: start).call
            end

            # True when a TTY consent prompt (or non-interactive Linux start) applies.
            #
            # @return [Boolean]
            def consent_needed?
              return false unless docker_runtime?

              probe = availability
              return false if settled_probe?(probe)

              start_supported?
            end

            # Non-TTY default: try systemd on Linux; never open Desktop GUI on macOS.
            #
            # @return [Boolean]
            def non_interactive_start?
              Support::HostOs.os_key != :macos
            end

            # @return [String]
            def prompt_message
              I18n.t("#{SCOPE}.prompt.#{resolution_os_key}")
            end

            # @return [Pipeline::Runtime::AvailabilityResult]
            def availability
              Engine.availability
            end

            # @return [Boolean]
            def docker_runtime?
              require_relative "../../../pipeline/runtime/platform_stack"
              Pipeline::Runtime::PlatformStack.runtime_name == "docker"
            rescue Pipeline::Runtime::RuntimeError
              true
            end

            # @return [Symbol]
            def resolution_os_key
              Support::HostOs.os_key == :macos ? :macos : :linux
            end

            # @param probe [Pipeline::Runtime::AvailabilityResult]
            # @return [Boolean]
            def permission_denied?(probe)
              probe.reason == :daemon_permission_denied
            end

            # @return [String, nil] the question to ask a person before starting the engine, when it is down and
            #   aethor can start it
            def start_question
              prompt_message if consent_needed?
            end

            # @return [Boolean] whether to start the engine without a person to ask
            def unattended_start?
              consent_needed? && non_interactive_start?
            end

            # @return [Class] the guidance for a socket the user may not open ({SocketGuidance})
            def socket_guidance
              SocketGuidance
            end

            # @return [void]
            def install_engine_packages
              Aethor::Host::ToolInstaller
                .entries
                .select { |tool| ENGINE_TOOL_NAMES.include?(tool.name) }
                .each { |tool| Aethor::Host::ToolInstaller.install(tool) }
            end

            private

            def settled_probe?(probe)
              probe.available? || permission_denied?(probe)
            end

            def start_supported?
              %i[macos linux].include?(Support::HostOs.os_key)
            end
          end

          # One ensure_engine invocation: install engine packages, then optionally start.
          class Ensure
            Result = Pipeline::Runtime::EngineResult

            def initialize(start:)
              @start = start
            end

            # @return [Pipeline::Runtime::EngineResult]
            def call
              return Result.new(status: :not_applicable, probe: nil) unless DockerEngine.docker_runtime?

              DockerEngine.install_engine_packages
              classify_after_packages
            end

            private

            attr_reader :start

            def classify_after_packages
              probe = DockerEngine.availability
              return Result.new(status: :ok, probe:) if probe.available?
              return Result.new(status: :permission_denied, probe:) if DockerEngine.permission_denied?(probe)
              return Result.new(status: :skipped, probe:) unless start

              ProviderStart.result_after_launch
            end
          end

          # Opens Docker Desktop or enables the systemd unit, then polls readiness.
          class ProviderStart
            Result = Pipeline::Runtime::EngineResult

            class << self
              # @return [Pipeline::Runtime::EngineResult]
              def result_after_launch
                call
                probe = DockerEngine.availability
                return Result.new(status: :started, probe:) if probe.available?
                return Result.new(status: :permission_denied, probe:) if DockerEngine.permission_denied?(probe)

                Result.new(status: :failed, probe:)
              end

              # @return [Boolean] whether the engine became reachable within the poll window
              def call
                launch
                poll_until_ready
              end

              private

              def launch
                if DockerEngine.resolution_os_key == :macos
                  Support::ProcessRunner.call("open", "-a", DESKTOP_APP)
                else
                  Support::ProcessRunner.call_interactive("sudo", "systemctl", "enable", "--now", "docker")
                end
              end

              def poll_until_ready
                deadline = monotonic_now + POLL_TIMEOUT_SECONDS
                loop do
                  return true if DockerEngine.availability.available?
                  return false if monotonic_now >= deadline

                  sleep(POLL_INTERVAL_SECONDS)
                end
              end

              def monotonic_now
                Process.clock_gettime(Process::CLOCK_MONOTONIC)
              end
            end
          end
        end
      end
    end
  end
end

require_relative "socket_guidance"
