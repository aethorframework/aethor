# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/target_reports"
require_relative "../../../extensions/target"

module Aethor
  module Interactors
    module Steps
      module Targets
        # `aethor rebuild NAME` for a target an extension adds ({Extensions::Target}): rebuilds it and prints the
        # report its +rebuild+ returns. A target with no +rebuild+ is refused with its name.
        class Rebuild < ::Aethor::Interactors::Base
          include Interactors::Concerns::TargetReports

          SCOPE = "interactors.steps.targets.rebuild"

          def call
            target = context.target
            return refuse(target.name) unless Aethor::Extensions::Target.rebuildable?(target)

            say_target_report(target.rebuild)
          end

          private

          def refuse(name)
            message = translate(:not_rebuildable, name:)
            say_status(:error, message, :red)
            fail_reported(message)
          end
        end
      end
    end
  end
end
