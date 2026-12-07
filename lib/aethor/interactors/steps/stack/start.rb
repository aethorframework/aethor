# frozen_string_literal: true

require_relative "../../base"
require_relative "concerns/lifecycle"
require_relative "../../concerns/tls_ca_install"
require_relative "../../concerns/staged_stack_start"
require_relative "../../concerns/docker_engine_ensure"
require_relative "../../concerns/apps_portal_link"
require_relative "../../concerns/renamed_stack_retire"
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
          include Interactors::Concerns::DockerEngineEnsure
          include Interactors::Concerns::AppsPortalLink
          include Interactors::Concerns::RenamedStackRetire

          ACTION = :start
          SCOPE = "interactors.steps.stack.start"

          def call
            ensure_docker_engine!
            warn_untrusted_ca_if_needed
            return fail_unavailable unless Pipeline::Runtime::PlatformStack.available?

            retire_renamed_stacks
            spin_staged_start
          end

          private

          def spin_staged_start
            result = spin_start
            announce_left_out_services
            announce_apps_portal if result == :started
            fail_reported(failure_error) if result == :failed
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
