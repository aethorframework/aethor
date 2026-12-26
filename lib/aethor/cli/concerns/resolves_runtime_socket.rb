# frozen_string_literal: true

require_relative "../../pipeline/runtime/platform_stack"

module Aethor
  module Cli
    module Concerns
      # Resolves the permission to use the runtime's socket for +aethor init+ (consent band), through the socket
      # guidance of the runtime's engine (+socket_guidance+; a runtime without one has nothing to resolve): it
      # offers the guidance's fix, then always soft-stops before the stack start with the guidance's next steps.
      # Included inside command +no_commands+.
      module ResolvesRuntimeSocket
        APPLY_ANNOUNCE = {
          applied: [:ok, :applied, :green],
          already_member: [:warn, :already_member, :yellow],
          failed: [:warn, :apply_failed, :yellow],
        }.freeze
        private_constant :APPLY_ANNOUNCE

        private

        # @return [Boolean] +true+ to continue bootstrap; +false+ after the socket stop
        def resolve_runtime_socket!
          return true unless socket_guidance&.consent_needed?

          ask_runtime_socket
          announce_runtime_socket_stop
          false
        end

        def socket_guidance
          @socket_guidance ||= Aethor::Pipeline::Runtime::PlatformStack.engine.socket_guidance
        end

        def socket_message(key)
          socket_guidance.message(key)
        end

        def ask_runtime_socket
          return offer_socket_fix if prompt.input.tty?

          shell.say_status(:warn, socket_message(:non_tty), :yellow)
        end

        def offer_socket_fix
          return unless prompt_yes?(socket_message(:prompt))

          status, key, color = APPLY_ANNOUNCE.fetch(socket_guidance.apply_group)
          shell.say_status(status, socket_message(key), color)
        end

        def announce_runtime_socket_stop
          shell.say_status(:warn, socket_message(:stopped), :yellow)
          socket_guidance.next_steps.each { |step| shell.say_status(:next, step, :cyan) }
        end
      end
    end
  end
end
