# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/target_reports"

module Aethor
  module Interactors
    module Steps
      module Targets
        # `aethor status NAME` for a target an extension adds ({Extensions::Target}): its state, its summary and its
        # detail. Exits 1 when it is not healthy, so a CI job can run it as a check.
        class Detail < ::Aethor::Interactors::Base
          include Interactors::Concerns::TargetReports

          def call
            say_target_report(context.target.report)
          end
        end
      end
    end
  end
end
