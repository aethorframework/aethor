# frozen_string_literal: true

module Aethor
  module Interactors
    module Concerns
      # Prints the {Extensions::TargetReport} of an extension's target: its state and summary on one status line
      # (green when healthy, yellow when not), then, for the detail, each line indented.
      module TargetReports
        private

        # @param report [Extensions::TargetReport]
        # @return [void]
        # @raise [Interactor::Failure] when the target is not healthy, so the command exits 1
        def say_target_report(report)
          line, details, failure = report.printout
          say_status(*line)
          details.each { |detail| say(detail) }
          fail_reported(failure) if failure
        end
      end
    end
  end
end
