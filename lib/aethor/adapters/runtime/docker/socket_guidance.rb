# frozen_string_literal: true

require "etc"

require_relative "../../../support/host_os"
require_relative "../../../support/process_runner"

module Aethor
  module Adapters
    module Runtime
      class Docker
        # Docker socket permission denied on Linux: the user is not in the +docker+ group. The engine answers it as
        # its +socket_guidance+ ({DockerEngine.socket_guidance}): the silent predicates, +usermod+ and the words the
        # consent shows; {Cli::Concerns::ResolvesRuntimeSocket} asks and announces.
        class SocketGuidance
          DOCKER_GROUP = "docker"
          MESSAGES = %i[prompt non_tty stopped applied already_member apply_failed].freeze
          SCOPE = "adapters.runtime.docker.socket_guidance"

          class << self
            # @param key [Symbol] one of {MESSAGES}
            # @return [String]
            def message(key)
              I18n.t("#{SCOPE}.#{key}")
            end

            # @return [Array<String>] what to do after the consent stops the start
            def next_steps
              Array(I18n.t("#{SCOPE}.next_steps"))
            end

            # True on Linux when the engine probe is +:daemon_permission_denied+.
            #
            # @return [Boolean]
            def consent_needed?
              return false if Support::HostOs.os_key == :macos

              DockerEngine.permission_denied?(DockerEngine.availability)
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

            def current_username
              Etc.getpwuid(Process.uid).name
            end
          end
        end
      end
    end
  end
end
