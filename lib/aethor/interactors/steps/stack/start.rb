# frozen_string_literal: true

require_relative "../../base"
require_relative "concerns/lifecycle"
require_relative "../../concerns/tls_ca_install"
require_relative "../../concerns/staged_stack_start"
require_relative "../../concerns/engine_ensure"
require_relative "../../concerns/apps_portal_link"
require_relative "../../concerns/renamed_stack_retire"
require_relative "../../concerns/failure_reasons"
require_relative "../../concerns/port_conflict_report"
require_relative "../../concerns/holds_workspace_lock"
require_relative "../../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Steps
      module Stack
        # Starts the local compose stack or a single service (`aethor up`).
        class Start < ::Aethor::Interactors::Base
          include Interactors::Steps::Stack::Concerns::Lifecycle
          include Interactors::Concerns::TlsCaInstall
          include Interactors::Concerns::StagedStackStart
          include Interactors::Concerns::EngineEnsure
          include Interactors::Concerns::AppsPortalLink
          include Interactors::Concerns::RenamedStackRetire
          include Interactors::Concerns::FailureReasons
          include Interactors::Concerns::PortConflictReport
          include Interactors::Concerns::HoldsWorkspaceLock

          ACTION = :start
          SCOPE = "interactors.steps.stack.start"

          def call
            ensure_engine!
            warn_untrusted_ca_if_needed
            return fail_unavailable unless Pipeline::Runtime::PlatformStack.available?

            holding_workspace(workspace_claims.start(service:)) { start_stack }
          end

          private

          def start_stack
            retire_renamed_stacks
            spin_staged_start
          end

          def spin_staged_start
            result = spin_start
            announce_left_out_services
            announce_apps_portal if result == :started
            fail_start if result == :failed
          end

          def fail_start
            report_failure_reasons
            report_port_conflicts
            fail_reported(failure_error)
          end

          def spin_start
            spin(refreshing_message) do |spinner|
              run_staged_start(spinner).tap { |status| finish(spinner, status) }
            end
          end

          def announce_left_out_services
            announce_skipped_services
            announce_uncloned_services
          end

          def starting_message
            service ? translate(:service_spinner, service: service) : translate(:spinner)
          end
        end
      end
    end
  end
end
