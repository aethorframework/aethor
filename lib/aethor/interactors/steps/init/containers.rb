# frozen_string_literal: true

require_relative "phase"
require_relative "../stack/soft_start"
require_relative "../workstation/bootstrap/consent"

module Aethor
  module Interactors
    module Steps
      module Init
        # The containers: one consent for the host changes they need, then the stack rendered and started.
        class Containers < Phase
          SCOPE = "interactors.steps.init.containers"

          flow Steps::Workstation::Bootstrap::Consent, Steps::Stack::SoftStart

          private

          # The consent comes first and nothing waits for it with the lock held: {Steps::Stack::SoftStart} holds it.
          def hold_workspace = yield

          def summary
            translate(context.stack_ready ? :started : :not_started)
          end
        end
      end
    end
  end
end
