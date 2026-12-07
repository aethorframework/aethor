# frozen_string_literal: true

require_relative "../../host/docker_socket_guidance"
require_relative "../../presenters/guidance/docker_socket"

module Aethor
  module Cli
    module Concerns
      # Resolves Docker socket permission for +aethor init+ (consent band).
      #
      # When Linux reports +:daemon_permission_denied+, optionally runs
      # +usermod -aG docker+, then always soft-stops before the stack start with
      # next-steps (re-login → +docker info+ → +aethor up+ / +aethor sync+).
      # Included inside command +no_commands+.
      module ResolvesDockerSocket
        APPLY_ANNOUNCE = {
          applied: [:ok, :applied_message, :green],
          already_member: [:warn, :already_member_message, :yellow],
          failed: [:warn, :apply_failed_message, :yellow],
        }.freeze
        private_constant :APPLY_ANNOUNCE

        private

        # @return [Boolean] +true+ to continue bootstrap; +false+ after socket stop
        def resolve_docker_socket!
          return true unless Aethor::Host::DockerSocketGuidance.consent_needed?

          if prompt.input.tty?
            offer_docker_group_enrollment
          else
            announce_non_tty_docker_socket
          end
          announce_docker_socket_stop
          false
        end

        def offer_docker_group_enrollment
          return unless prompt_yes?(Aethor::Presenters::Guidance::DockerSocket.prompt_message)

          announce_docker_group_apply(Aethor::Host::DockerSocketGuidance.apply_group)
        end

        # @param outcome [Symbol] +:applied+, +:already_member+, or +:failed+
        # @return [void]
        def announce_docker_group_apply(outcome)
          status, message, color = APPLY_ANNOUNCE.fetch(outcome)
          shell.say_status(status, Aethor::Presenters::Guidance::DockerSocket.public_send(message), color)
        end

        def announce_non_tty_docker_socket
          shell.say_status(:warn, Aethor::Presenters::Guidance::DockerSocket.non_tty_message, :yellow)
        end

        def announce_docker_socket_stop
          shell.say_status(:warn, Aethor::Presenters::Guidance::DockerSocket.stopped_message, :yellow)
          Aethor::Presenters::Guidance::DockerSocket.next_steps.each do |step|
            shell.say_status(:next, step, :cyan)
          end
        end
      end
    end
  end
end
