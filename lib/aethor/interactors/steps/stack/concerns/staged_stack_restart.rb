# frozen_string_literal: true

require_relative "../../../../pipeline/runtime/platform_stack"
require_relative "../../../concerns/spinner_heartbeat"

module Aethor
  module Interactors
    module Steps
      module Stack
        module Concerns
          # Shared refresh → restart spinner staging for {Commands::Local::Restart}.
          #
          # Including classes hold the workspace lock ({Interactors::Concerns::HoldsWorkspaceLock}) and must expose
          # +#service+ (nil when restarting the full stack).
          # Never installs the TLS CA (restart is not a trust-consent path).
          module StagedStackRestart
            include Interactors::Concerns::SpinnerHeartbeat

            private

            # Refreshes compose (including Apps Portal assets), then restarts.
            #
            # @param spinner [AethorKit::Spinner::Session]
            # @return [Symbol] +:restarted+, +:failed+, or other PlatformStack statuses
            def run_staged_restart(spinner)
              spinner.update(refreshing_message)
              return :failed unless holding_render { Pipeline::Runtime::PlatformStack.refresh } == :refreshed

              holding_workspace(workspace_claims.start(service:)) { run_compose_restart(spinner) }
            end

            def run_compose_restart(spinner)
              label = restarting_message
              spinner.update(label)
              with_spinner_heartbeat(spinner, label) do
                Pipeline::Runtime::PlatformStack.restart(**{ service: service }.compact)
              end
            end

            def refreshing_message
              translate(:spinner_refreshing)
            end

            def restarting_message
              service ? translate(:service_spinner, service: service) : translate(:spinner)
            end
          end
        end
      end
    end
  end
end
