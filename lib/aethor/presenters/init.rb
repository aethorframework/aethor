# frozen_string_literal: true

require "interactor"
require_relative "init/recorder"
require_relative "../support/kit"
require_relative "report/steps"

module Aethor
  module Presenters
    # The output of `aethor init`: one line per phase, then the apps portal and the next steps.
    #
    # While a phase runs, a {Recorder} keeps what its steps say. A phase that went well prints one line; one
    # with warnings prints them under its line; one that failed or halted prints all its steps said.
    # {Verbose} (+-v+) prints the title of each phase and lets its steps print as they go.
    class Init
      SCOPE = "presenters.init"
      PROBLEM_LEAD = "- "

      class << self
        # The logo ends with a blank line, which the next steps already start with.
        #
        # @param note [String, nil]
        # @return [Array<String>] the logo with +note+ beside it, or +note+ alone where it shows no logo
        def beside_logo(note)
          art = AethorKit::Logo.lines(side: (note && [note]))
          art.empty? ? [note].compact : art[...-1]
        end
      end

      # @param shell [Thor::Shell]
      # @param labels [Array<String>] the labels of every phase, to line up their summaries
      # @param writer [AethorKit::Report::Writer]
      def initialize(shell, labels:, writer: AethorKit::Report::Writer.new(shell))
        @writer = writer
        @width = labels.map(&:size).max.to_i
      end

      # Runs one phase: the block runs its steps on +context+ and returns the summary of its line.
      #
      # @param label [String]
      # @param context [Interactor::Context] its +shell+ is swapped for a {Recorder} while the block runs
      # @yieldreturn [String] the summary
      # @return [void]
      # @raise [Interactor::Failure] when a step failed or halted, after the phase printed what it said
      def phase(label, context, &)
        Recorder.swap(context) { |recorder| finished(label, record(label, recorder, context, &), recorder) }
      end

      # The end of a run that started the workspace: the logo with the apps portal beside it (the portal
      # alone where the terminal shows no logo), then the next steps.
      #
      # @param steps [Array<#action, #purpose>]
      # @param portal [String, nil] the apps portal URL, when the stack serves one
      # @return [void]
      def started(steps:, portal: nil)
        lines = self.class.beside_logo(portal && I18n.t("#{SCOPE}.portal", url: writer.strong(portal)))
        writer.line unless lines.empty?
        lines.each { |line| writer.line(line) }
        stopped(steps:)
      end

      # The end of a run whose containers did not start: the next steps.
      #
      # @param steps [Array<#action, #purpose>]
      # @return [void]
      def stopped(steps:)
        Report::Steps.new(writer).next_steps(steps)
      end

      private

      attr_reader :writer

      # A halt replays what the steps said; a failure heads it with the error line of the phase.
      def record(label, recorder, context)
        yield
      rescue StandardError
        status(:error, label) unless context.halted
        recorder.replay
        raise
      end

      def finished(label, summary, recorder)
        problems = recorder.problems
        status(problems.empty? ? :ok : :warning, label, summary)
        problems.each { |problem| writer.item(problem, lead: PROBLEM_LEAD) }
      end

      def status(kind, label, summary = nil)
        title = writer.accent(summary ? label.ljust(@width) : label)
        writer.status(kind, [title, summary].compact.join("  "), AethorKit::Style.status(kind))
      end
    end
  end
end

require_relative "init/verbose"
