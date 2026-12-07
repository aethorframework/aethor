# frozen_string_literal: true

require_relative "next_step"
require_relative "repair"
require_relative "section"

module Aethor
  module Pipeline
    module Doctor
      # Aggregated output of a platform diagnostic run.
      Report = Data.define(:findings) do
        # @return [Boolean]
        def healthy?
          findings.none?(&:error?)
        end

        # @return [Boolean]
        def clean?
          errors.empty? && warnings.empty?
        end

        # @return [Array<Finding>]
        def errors
          findings.select(&:error?)
        end

        # @return [Array<Finding>]
        def warnings
          findings.select(&:warning?)
        end

        # @return [Array<Section::Group>] each section that has findings, in {Section::ORDER}
        def sections
          Section.groups(findings)
        end

        # @return [Array<Symbol>] what `aethor doctor --fix` can repair, each once, in {Repair::ORDER}
        def repairs
          Repair.sorted(findings.flat_map(&:repairs))
        end

        # What to do, errors first: each step once, and the repairs as one `aethor doctor --fix`.
        #
        # @return [Array<NextStep>]
        def next_steps
          fix = NextStep.new(action: Repair::COMMAND, purpose: Repair.purposes(repairs))
          NextStep.merge(problems.flat_map { |finding| finding.steps_with(fix) })
        end

        # @return [Array<NextStep>] what to do besides the repairs, each step once
        def manual_steps
          NextStep.merge(problems.flat_map(&:next_steps))
        end

        private

        def problems
          errors + warnings
        end
      end
    end
  end
end
