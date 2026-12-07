# frozen_string_literal: true

module Aethor
  module Presenters
    module Report
      # The lists that close a report: the numbered next steps, and a plain list under a title.
      class Steps
        SCOPE = "presenters.report.steps"
        INDENT = "  "
        # An action longer than this does not push the purposes of the others further right.
        MAX_ACTION_WIDTH = 28

        class << self
          # @param steps [Array<#action, #purpose>]
          # @return [Integer] the column the purposes start at, after the actions
          def action_width(steps)
            widths = steps.select(&:purpose).map { |step| step.action.size }
            [widths.max.to_i, MAX_ACTION_WIDTH].min
          end
        end

        # @param writer [Writer]
        def initialize(writer)
          @writer = writer
        end

        # @param steps [Array<#action, #purpose>] e.g. {Pipeline::Doctor::NextStep}
        # @return [void]
        def next_steps(steps)
          return if steps.empty?

          heading(I18n.t("#{SCOPE}.next_steps"))
          width = self.class.action_width(steps)
          steps
            .each
            .with_index(1) { |step, number| say_step(step, "#{number}. ", width) }
        end

        # @param title [String]
        # @param texts [Array<String>]
        # @return [void]
        def list(title, texts)
          heading(title)
          texts.each { |text| writer.item(text, lead: "- ", indent: INDENT) }
        end

        private

        attr_reader :writer

        def heading(title)
          writer.line
          writer.line(writer.accent(title))
        end

        # The purpose wraps under itself, after the padded action.
        def say_step(step, number, width)
          action = step.action
          purpose = step.purpose
          return writer.item(writer.strong(action), lead: number, indent: INDENT) unless purpose

          writer.item(purpose, lead: "#{number}#{writer.strong(action.ljust(width))}  ", indent: INDENT) do |line|
            writer.muted(line)
          end
        end
      end
    end
  end
end
