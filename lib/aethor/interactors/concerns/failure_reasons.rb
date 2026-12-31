# frozen_string_literal: true

require_relative "../../pipeline/runtime/failure_report"

module Aethor
  module Interactors
    module Concerns
      # Says why an action on the stack failed when a render or a stack listener refused it: the action only answers
      # +:failed+, and without this the person reads "Unable to start" and the runtime's own lines.
      #
      # Including classes must respond to +#say_status+.
      module FailureReasons
        private

        # @return [Boolean] whether there was a reason to say
        def report_failure_reasons
          Pipeline::Runtime::FailureReport.take.each { |reason| say_status(:error, reason, :red) }.any?
        end
      end
    end
  end
end
