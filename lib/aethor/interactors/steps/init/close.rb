# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/doctor/next_step"
require_relative "../../concerns/apps_portal_link"
require_relative "../../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Steps
      module Init
        # The end of `aethor init`: the apps portal URL when the stack serves it, and what to do next, which
        # depends on whether the containers started.
        class Close < Base
          SCOPE = "interactors.steps.init.close"

          def call
            report = context.init_report
            return report.stopped(steps: stopped_steps) unless started?

            report.started(steps: running_steps, portal: Concerns::AppsPortalLink::Portal.url)
          end

          private

          def started?
            context.stack_ready || Pipeline::Runtime::PlatformStack.running?
          end

          def running_steps
            service = Array(context.service_names).first || translate(:app)
            [step("aethor status", :status), step("aethor shell #{service}", :shell)]
          end

          def stopped_steps
            steps = [step("aethor doctor", :doctor), step("aethor up", :up)]
            context.initialize_projects ? steps << step("aethor sync", :sync) : steps
          end

          def step(action, purpose)
            Pipeline::Doctor::NextStep.new(action:, purpose: translate("purposes.#{purpose}"))
          end
        end
      end
    end
  end
end
