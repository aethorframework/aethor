# frozen_string_literal: true

require_relative "../pipeline/doctor/first_steps"
require_relative "../pipeline/doctor/repair"
require_relative "../support/kit"
require_relative "doctor/sections"
require_relative "report/steps"

module Aethor
  module Presenters
    # Renders {Pipeline::Doctor::Report} to a Thor shell.
    #
    # It observes the engine: while a check runs, a terminal shows which one. The report is short: one line
    # per section ({Sections}), the problems under theirs, the counts and one list of next steps. {Verbose}
    # prints each check instead, as it ends.
    class Doctor
      SCOPE = "presenters.doctor"

      # Formats +N noun(s)+ for doctor summary counts.
      module CountLabel
        SCOPE = "presenters.doctor.nouns"

        module_function

        # @param count [Integer]
        # @param noun [Symbol, String]
        # @return [String]
        def call(count, noun)
          I18n.t("#{SCOPE}.#{noun}", count:)
        end
      end

      # @param shell [Thor::Shell]
      # @param writer [AethorKit::Report::Writer]
      # @param progress [Progress]
      def initialize(shell, writer: AethorKit::Report::Writer.new(shell), progress: Progress.new)
        @writer = writer
        @progress = progress
      end

      # Shows, on a terminal, which check is running; the next check replaces it.
      #
      # @param id [Symbol]
      # @return [void]
      def started(id)
        @progress.show(id)
      end

      # The spinner goes on to the next check; the report clears it ({#sections}).
      #
      # @param _finding [Pipeline::Doctor::Finding] the finding of the check that ended
      # @return [void]
      def finished(_finding); end

      # The short report of the sections.
      #
      # @param report [Pipeline::Doctor::Report]
      # @return [void]
      def sections(report)
        clear_progress
        Sections.new(writer).call(report)
      end

      # The counts and what to do next. With no problem, the next steps are how to get the workspace going
      # ({Pipeline::Doctor::FirstSteps}).
      #
      # @param report [Pipeline::Doctor::Report]
      # @param steps [Array<Pipeline::Doctor::NextStep>] what to list; by default the report's, repairs included
      # @return [void]
      def summary(report, steps = report.next_steps)
        blank
        return closing(I18n.t("#{SCOPE}.problem_free"), Pipeline::Doctor::FirstSteps.call) if report.clean?

        closing(counts_line(report), steps)
      end

      # What `aethor doctor --fix` would repair.
      #
      # @param repairs [Array<Symbol>]
      # @return [void]
      def repairs(repairs)
        Report::Steps.new(writer).list(
          I18n.t("#{SCOPE}.can_fix"),
          repairs.map { |repair| Pipeline::Doctor::Repair.description(repair) },
        )
      end

      # @param key [Symbol] a message of the fix (+nothing_to_fix+, +nothing_changed+, +run_with_yes+,
      #   +needs_terminal+)
      # @param values [Hash] what the message interpolates
      # @return [void]
      def fix_note(key, **values)
        blank
        writer.item(I18n.t("#{SCOPE}.fix.#{key}", **values), lead: "", indent: "")
      end

      # Writes a blank line before and after what the block prints.
      #
      # @return [Object] what the block returns
      def framed
        blank
        yield.tap { blank }
      end

      # @return [void]
      def blank
        writer.line
      end

      # The transient "checking <id>..." line, written only when stdout is a terminal: the bolt of the
      # spinner ({AethorKit::Spinner::Bolt}) in the status column, kept spinning from one check to the next.
      class Progress
        CLEAR = "\r\e[2K"

        # @param out [IO]
        def initialize(out: $stdout)
          @out = out
          @spinner = nil
        end

        # @param id [Symbol]
        # @return [void]
        def show(id)
          return unless @out.tty?

          title = I18n.t("#{SCOPE}.checking", check: id)
          return @spinner.update(title:) if @spinner

          @spinner = AethorKit::Spinner.build(title, output: @out)
          @spinner.auto_spin
        end

        # @return [void]
        def clear
          return unless @spinner

          @spinner.stop
          @out.print(CLEAR)
          @spinner = nil
        end
      end

      private

      attr_reader :writer

      def clear_progress
        @progress.clear
      end

      def closing(headline, steps)
        writer.line(headline)
        Report::Steps.new(writer).next_steps(steps)
      end

      def counts_line(report)
        body = [
          segment(report.errors.size, :error),
          segment(report.warnings.size, :warning),
        ].compact.join(I18n.t("#{SCOPE}.counts_joiner"))
        I18n.t("#{SCOPE}.counts_found", body:)
      end

      def segment(count, status)
        return if count.zero?

        writer.bold(CountLabel.call(count, status), AethorKit::Style.status(status))
      end
    end
  end
end

require_relative "doctor/verbose"
