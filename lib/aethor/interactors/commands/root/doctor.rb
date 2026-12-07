# frozen_string_literal: true

require_relative "../../base"
require_relative "../../steps/doctor/report"
require_relative "../../steps/doctor/fix"

module Aethor
  module Interactors
    module Commands
      module Root
        # Validates platform configuration, graph integrity, and runtime health
        # (`aethor doctor`). With +fix+ (+--fix+) it offers to repair what aethor can repair on this
        # machine, and reports again once it did.
        class Doctor < Base
          def call
            context.fix ? Steps::Doctor::Fix.call!(context) : Steps::Doctor::Report.call!(context)
          end
        end
      end
    end
  end
end
