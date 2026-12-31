# frozen_string_literal: true

require_relative "../networking/errors"
require_relative "../rendering/errors"

module Aethor
  module Pipeline
    module Runtime
      # Why the last action on the stack in this thread failed around the runtime: what a render or a stack listener
      # refused it with. The action itself only answers +:failed+, so the command that ran it takes the reasons (and
      # clears them) to say them once its spinner has finished.
      module FailureReport
        # What a render or a stack listener refuses an action with.
        REFUSALS = [Networking::NetworkingError, Rendering::RenderError].freeze
        THREAD_KEY = :aethor_runtime_failure_report

        module_function

        # Runs an action on the stack, keeping what a render or a stack listener refused it with.
        #
        # @yieldreturn [Symbol] the action's status
        # @return [Symbol] the block's status, or +:failed+ when a render or a stack listener refused
        def watch
          Thread.current[THREAD_KEY] = nil
          yield
        rescue *REFUSALS => error
          refused(error)
        end

        # @return [Array<String>] the reasons, and clears them
        def take
          thread = Thread.current
          reasons = thread[THREAD_KEY] || []
          thread[THREAD_KEY] = nil
          reasons
        end

        # @param error [StandardError] one of {REFUSALS}
        # @return [Symbol] +:failed+
        def refused(error)
          Thread.current[THREAD_KEY] = reasons_of(error)
          :failed
        end

        # @param error [StandardError]
        # @return [Array<String>] the messages of a {Networking::NetworkingError}, the message of another
        def reasons_of(error) = error.is_a?(Networking::NetworkingError) ? error.messages : [error.message]
      end
    end
  end
end
