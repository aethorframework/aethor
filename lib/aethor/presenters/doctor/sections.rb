# frozen_string_literal: true

require_relative "../../pipeline/doctor/section"
require_relative "../../support/kit"

module Aethor
  module Presenters
    class Doctor
      # The short report: one line per section, and under a section with problems, one line per problem.
      class Sections
        PROBLEM_LEAD = "- "

        # @param writer [AethorKit::Report::Writer]
        def initialize(writer)
          @writer = writer
        end

        # @param report [Pipeline::Doctor::Report]
        # @return [void]
        def call(report)
          groups = report.sections
          width = Pipeline::Doctor::Section.label_width(groups)
          groups.each { |group| render(group, width) }
        end

        private

        attr_reader :writer

        def render(group, width)
          worst = group.worst
          unless worst
            return writer.status(
              :ok,
              "#{writer.accent(group.label.ljust(width))}  #{group.summary}",
              AethorKit::Style.status(:ok),
            )
          end

          say_problems(group, *worst.status_presentation)
        end

        def say_problems(group, label, color)
          writer.status(label, writer.accent(group.label), color)
          group.problem_lines.each { |line| writer.item(line, lead: PROBLEM_LEAD) }
        end
      end
    end
  end
end
