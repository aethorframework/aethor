# frozen_string_literal: true

require "etc"

require_relative "../support/host_os"
require_relative "../support/process_runner"
require_relative "../adapters/runtime/docker/docker_engine"

module Aethor
  module Host
    # Silent predicates and +usermod+ for Docker socket permission denied.
    #
    # Operator copy lives on {Presenters::Guidance::DockerSocket}; Thor announce
    # lives in {Cli::Concerns::ResolvesDockerSocket}.
    class DockerSocketGuidance
      DOCKER_GROUP = "docker"

      class << self
        # True when the active runtime is Docker on Linux and the engine probe is
        # +:daemon_permission_denied+.
        #
        # @return [Boolean]
        def consent_needed?
          return false unless linux_docker?

          Adapters::Runtime::Docker::DockerEngine
            .permission_denied?(Adapters::Runtime::Docker::DockerEngine.availability)
        end

        # Adds the current user to the +docker+ group when missing from +/etc/group+.
        #
        # @return [Symbol] +:already_member+, +:applied+, or +:failed+
        def apply_group
          return :already_member if group_member?

          ok = Support::ProcessRunner.call_interactive("sudo", "usermod", "-aG", DOCKER_GROUP, current_username)
          ok ? :applied : :failed
        end

        # @return [Boolean]
        def group_member?
          group = Etc.getgrnam(DOCKER_GROUP)
          group.mem.include?(current_username) || group.gid == Process.gid
        rescue ArgumentError
          false
        end

        private

        def linux_docker?
          Support::HostOs.os_key != :macos && Adapters::Runtime::Docker::DockerEngine.docker_runtime?
        end

        def current_username
          Etc.getpwuid(Process.uid).name
        end
      end
    end
  end
end
