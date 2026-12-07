# frozen_string_literal: true

module Aethor
  module Pipeline
    module Doctor
      # One thing to do after the report: a command (or a short instruction) and, optionally, what it does.
      # The report lists each once, however many findings ask for it.
      NextStep = Data.define(:action, :purpose) do
        # @param action [String]
        # @param purpose [String, nil] blank is none
        def initialize(action:, purpose: nil)
          text = purpose.to_s.strip
          super(action:, purpose: (text unless text.empty?))
        end

        # @return [String] +action: purpose+, or the action alone
        def to_s
          [action, purpose].compact.join(": ")
        end

        class << self
          # @param step [NextStep, String, #to_s]
          # @return [NextStep, nil] nil for a blank one
          def coerce(step)
            return step if step.is_a?(NextStep)

            text = step.to_s.strip
            new(action: text) unless text.empty?
          end

          # @param steps [Array<NextStep>]
          # @return [Array<NextStep>] one step per action, in the order they first appear, with each thing
          #   the steps of that action do
          def merge(steps)
            steps.group_by(&:action).map do |action, same|
              new(action:, purpose: same.filter_map(&:purpose).uniq.join(", "))
            end
          end
        end
      end
    end
  end
end
