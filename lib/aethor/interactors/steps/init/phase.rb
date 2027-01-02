# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/holds_workspace_lock"

module Aethor
  module Interactors
    module Steps
      module Init
        # One phase of `aethor init`: a flow of steps that {Presenters::Init} reports as one line, with the
        # summary the phase gives once its steps ran. A subclass declares its +flow+ and its +SCOPE+, whose
        # +label+ names the phase. A phase writes the workspace, so it holds its lock
        # ({Interactors::Concerns::HoldsWorkspaceLock}) unless its subclass asks a question first and holds it after.
        class Phase < Base
          include Interactor::Flow
          include Interactors::Concerns::HoldsWorkspaceLock

          class << self
            # @return [String]
            def label
              I18n.t("#{self::SCOPE}.label")
            end
          end

          def call
            context.init_report.phase(self.class.label, context) do
              hold_workspace do
                run_flow_steps
                summary
              end
            end
          end

          private

          # The phase's writing part runs holding the workspace lock. A phase that asks a question first overrides this
          # and holds the lock in the step that writes.
          def hold_workspace(&) = holding_workspace(workspace_claims.everything, &)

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
