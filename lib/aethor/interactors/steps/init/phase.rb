# frozen_string_literal: true

require_relative "../../base"

module Aethor
  module Interactors
    module Steps
      module Init
        # One phase of `aethor init`: a flow of steps that {Presenters::Init} reports as one line, with the
        # summary the phase gives once its steps ran. A subclass declares its +flow+ and its +SCOPE+, whose
        # +label+ names the phase.
        class Phase < Base
          include Interactor::Flow

          class << self
            # @return [String]
            def label
              I18n.t("#{self::SCOPE}.label")
            end
          end

          def call
            context.init_report.phase(self.class.label, context) do
              run_flow_steps
              summary
            end
          end

          private

          # A skipped optional step says nothing, even with -v: the step before it (the gate) says why.
          def skip_optional_step(_step); end

          # @return [String] what the line of the phase says after its label
          def summary
            raise(NotImplementedError, "Subclasses must implement the #{__method__} method")
          end
        end
      end
    end
  end
end
