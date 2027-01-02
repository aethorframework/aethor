# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/holds_workspace_lock"
require_relative "../../steps/stack/concerns/lifecycle"
require_relative "../../steps/stack/concerns/staged_stack_restart"
require_relative "../../concerns/apps_portal_link"
require_relative "../../concerns/failure_reasons"
require_relative "../../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Commands
      module Local
        # Restarts the local compose stack or a single service.
        #
        # Soft restart (+compose restart+, no recreate) after a compose refresh so
        # static Apps Portal assets pick up template / catalog changes.
        class Restart < ::Aethor::Interactors::Base
          include Interactors::Concerns::HoldsWorkspaceLock
          include Interactors::Steps::Stack::Concerns::Lifecycle
          include Interactors::Steps::Stack::Concerns::StagedStackRestart
          include Interactors::Concerns::AppsPortalLink
          include Interactors::Concerns::FailureReasons

          ACTION = :restart
          SCOPE = "interactors.commands.local.restart"

          def call
            return fail_unavailable unless Pipeline::Runtime::PlatformStack.available?

            holding_workspace(workspace_claims.start(service:)) do
              spin(refreshing_message) { |spinner| restart_stack(spinner) }
            end
            announce_apps_portal
          end

          private

          def restart_stack(spinner)
            result = run_staged_restart(spinner)
            finish(spinner, result)
            fail_restart if result == :failed
          end

          def fail_restart
            report_failure_reasons
            fail_reported(failure_error)
          end
        end
      end
    end
  end
end
