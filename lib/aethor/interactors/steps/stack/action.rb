# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../concerns/spinner_heartbeat"
require_relative "concerns/lifecycle"

module Aethor
  module Interactors
    module Steps
      module Stack
        # Runs one compose lifecycle action and reports the result.
        #
        # Subclasses declare +ACTION+, plus {#invoke} / {#start_message}.
        # Outcome copy comes from {Steps::Stack::Concerns::Lifecycle#messages}.
        # Used by {Interactors::Commands::Local::Down}; Up/Restart compose
        # {Steps::Stack::Concerns::Lifecycle} without inheriting this Template
        # Method.
        class Action < Base
          include Interactors::Concerns::SpinnerHeartbeat
          include Steps::Stack::Concerns::Lifecycle

          def call
            return fail_unavailable unless Pipeline::Runtime::PlatformStack.available?

            spin(start_message) { |spinner| run_action(spinner) }
          end

          private

          def run_action(spinner)
            result = with_spinner_heartbeat(spinner, start_message) { invoke }
            finish(spinner, result)
            fail_reported(failure_error) if result == :failed
          end

          def invoke
            raise(NotImplementedError, "Subclasses must implement the #{__method__} method")
          end

          def start_message
            raise(NotImplementedError, "Subclasses must implement the #{__method__} method")
          end
        end
      end
    end
  end
end
