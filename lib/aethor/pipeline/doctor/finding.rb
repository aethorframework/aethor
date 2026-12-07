# frozen_string_literal: true

require_relative "next_step"
require_relative "schema"
require_relative "../../support/kit"

module Aethor
  module Pipeline
    module Doctor
      # The result of one check. {Checks::Base} builds it, with {FINDING_DEFAULTS} for what a check leaves out.
      #
      # * +message+: one line, what the check found (the line `doctor -v` prints).
      # * +resolution+: what to do about it, a String, a {NextStep} or an Array of either, or nil.
      # * +details+: the lines the report shows under the section of a problem; +message+ when empty.
      # * +repairs+: what `aethor doctor --fix` can do to clear it ({Repair}).
      # * +note+: for a passing check, a few words the all-clear section line shows (`profile default`).
      # * +section+: set by the engine from the check ({Section}).
      Finding = Data.define(:id, :status, :message, :resolution, :details, :repairs, :note, :section) do
        STATUS_LABELS = {
          Schema::STATUS_OK => [:ok, AethorKit::Style.status(:ok)],
          Schema::STATUS_WARNING => [:warning, AethorKit::Style.status(:warning)],
          Schema::STATUS_ERROR => [:error, AethorKit::Style.status(:error)],
        }.freeze

        # @return [Boolean]
        def error?
          status == Schema::STATUS_ERROR
        end

        # @return [Boolean]
        def warning?
          status == Schema::STATUS_WARNING
        end

        # @return [Boolean]
        def problem?
          error? || warning?
        end

        # @return [Array(Symbol, Symbol)] Thor status label and color
        def status_presentation
          STATUS_LABELS.fetch(status)
        end

        # @return [String] +id: message+, the line of the check in `doctor -v`
        def headline
          "#{id}: #{message}"
        end

        # @return [Array<String>] the lines of the problem under its section
        def problem_lines
          details.empty? ? [message] : details
        end

        # @return [Array<NextStep>]
        def next_steps
          Array(resolution).filter_map { |step| NextStep.coerce(step) }
        end

        # @param fix [NextStep] the `aethor doctor --fix` step of the report
        # @return [Array<NextStep>] its own steps, after +fix+ when the fix can repair it
        def steps_with(fix)
          repairs.empty? ? next_steps : [fix, *next_steps]
        end
      end

      # What a finding has when its check does not say.
      FINDING_DEFAULTS = {
        details: [],
        repairs: [],
        note: nil,
        section: :workspace,
      }.freeze
    end
  end
end
