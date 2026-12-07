# frozen_string_literal: true

module Aethor
  module Pipeline
    module Runtime
      # Services the last +up+ in this thread left out, for the command to report once its
      # progress spinner has finished. +up+ records it; the command takes it (and clears it).
      module StartReport
        THREAD_KEY = :aethor_runtime_start_report

        module_function

        # @param skipped [Hash{String => Array}] see {ComposeStartPlan::Plan#skipped}
        # @return [void]
        def record(skipped)
          Thread.current[THREAD_KEY] = skipped
        end

        # @return [Hash{String => Array}] and clears it
        def take
          thread = Thread.current
          skipped = thread[THREAD_KEY] || {}
          thread[THREAD_KEY] = nil
          skipped
        end
      end
    end
  end
end
