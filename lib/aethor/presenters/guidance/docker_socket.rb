# frozen_string_literal: true

require_relative "../guidance"

module Aethor
  module Presenters
    module Guidance
      # Consent and next-steps copy for Docker socket permission denied.
      #
      # Silent ops (+consent_needed?+, +apply_group+) stay on
      # {Host::DockerSocketGuidance}; Thor announce lives in
      # {Cli::Concerns::ResolvesDockerSocket}.
      class DockerSocket
        include Guidance

        SCOPE = "presenters.guidance.docker_socket"

        class << self
          # @return [String]
          def prompt_message
            translate(:prompt)
          end

          # @return [String]
          def non_tty_message
            translate(:non_tty)
          end

          # @return [String]
          def stopped_message
            translate(:stopped)
          end

          # @return [String]
          def applied_message
            translate(:applied)
          end

          # @return [String]
          def already_member_message
            translate(:already_member)
          end

          # @return [String]
          def apply_failed_message
            translate(:apply_failed)
          end

          # @return [Array<String>]
          def next_steps
            Array(translate(:next_steps))
          end
        end
      end
    end
  end
end
