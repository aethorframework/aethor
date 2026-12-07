# frozen_string_literal: true

require_relative "../../pipeline/doctor/repair"
require_relative "sections"

module Aethor
  module Presenters
    class Doctor
      # `aethor doctor -v`: each check prints its line, its problems and what to do as soon as it ends, the
      # way the checks see it. The counts and the next steps close it as in the short report.
      class Verbose < Doctor
        STEP_LEAD = "-> "

        class << self
          # @param finding [Pipeline::Doctor::Finding]
          # @return [Array<Array(String, String)>] the details, then the steps, each with its lead
          def lines(finding)
            fix = finding.repairs.empty? ? [] : [Pipeline::Doctor::Repair::COMMAND]
            finding.details.map { |text| [text, Sections::PROBLEM_LEAD] } +
              [*finding.next_steps.map(&:to_s), *fix].map { |text| [text, STEP_LEAD] }
          end
        end

        # @param finding [Pipeline::Doctor::Finding]
        # @return [void]
        def finished(finding)
          clear_progress
          label, color = finding.status_presentation
          writer.status(label, finding.headline, color)
          self.class.lines(finding).each { |text, lead| writer.item(text, lead:) }
        end

        # The checks already printed their lines.
        #
        # @param _report [Pipeline::Doctor::Report]
        # @return [void]
        def sections(_report)
          clear_progress
        end
      end
    end
  end
end
