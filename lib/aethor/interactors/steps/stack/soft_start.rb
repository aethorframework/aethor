# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../concerns/tls_ca_install"
require_relative "../../concerns/staged_stack_start"
require_relative "../../concerns/engine_ensure"
require_relative "../../concerns/holds_workspace_lock"
require_relative "../../concerns/renamed_stack_retire"
require_relative "../../../pipeline/graph/builder"
require_relative "../../../pipeline/networking/schema"
require_relative "../../../pipeline/networking/tls_policy"
require_relative "../../../pipeline/networking/tls_provisioner"

module Aethor
  module Interactors
    module Steps
      module Stack
        # Best-effort compose start during workstation bootstrap.
        #
        # Unlike {Steps::Stack::Start}, a missing runtime warns and succeeds so
        # bootstrap can continue (project steps soft-skip). Start failure with a
        # reachable runtime fails hard ({Pipeline::Runtime::PlatformStack.start} also fails when
        # +:started+ but +running?+ is false). Missing the tool of the active TLS
        # policy warns and succeeds so init can finish; run +aethor doctor
        # --fix+ then +aethor up+. A running stack is refreshed and started again, so
        # repositories cloned since the last render join the Compose artifact (and the
        # apps portal). Sets +context.stack_ready+ on +:started+ so
        # {Steps::Workstation::Bootstrap::Persist} can mark the workstation.
        # Forwards +context.install_ca+ into compose refresh / TLS provision.
        class SoftStart < Base
          include Interactors::Concerns::TlsCaInstall
          include Interactors::Concerns::StagedStackStart
          include Interactors::Concerns::EngineEnsure
          include Interactors::Concerns::RenamedStackRetire
          include Interactors::Concerns::HoldsWorkspaceLock

          SCOPE = "interactors.steps.stack.soft_start"

          # Detects an active TLS policy whose tool is not installed.
          module TlsToolGate
            module_function

            # @return [Class, nil] the TLS adapter the profile needs, when its tool is missing
            def missing_adapter
              adapter = Pipeline::Networking::TlsProvisioner.adapter_of(Pipeline::Graph::Builder.build_defaults)
              adapter if adapter && !adapter.available?
            end
          end
          private_constant :TlsToolGate

          def call
            ensure_engine!
            holding_workspace(workspace_claims.everything) { soft_start }
          end

          private

          def soft_start
            return announce_skip unless Pipeline::Runtime::PlatformStack.available?
            missing = TlsToolGate.missing_adapter
            return announce_tls_tool_skip(missing) if missing

            warn_untrusted_ca_if_needed
            start_with_spinner
          end

          def start_with_spinner
            retire_renamed_stacks
            result = spinner_start
            announce_skipped_services
            fail_reported(translate(:fail_error)) unless result == :started
            context.stack_ready = true
          end

          def spinner_start
            spin(refreshing_message) do |spinner|
              run_staged_start(spinner).tap do |status|
                spinner.map_outcome(status, outcomes, fallback: [:error, translate(:unexpected)])
              end
            end
          end

          def outcomes
            {
              started: [:success, translate(:started)],
              failed: [:error, translate(:failed)],
            }
          end

          def announce_skip
            guidance = Pipeline::Runtime::PlatformStack.unavailable_guidance
            if guidance
              say_status(:warn, translate(:skip_detail, message: guidance.fetch(:message)), :yellow)
              guidance.fetch(:resolution).each { |step| say_status(:warn, step, :yellow) }
            else
              say_status(:warn, translate(:skip), :yellow)
            end
          end

          def announce_tls_tool_skip(adapter)
            say_status(:warn, translate(:tls_tool_skip, tool: adapter.command), :yellow)
          end

          def service
            nil
          end
        end
      end
    end
  end
end
