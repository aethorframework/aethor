# frozen_string_literal: true

require "yaml"

require_relative "../../base"
require_relative "../../concerns/holds_workspace_lock"
require_relative "../../concerns/spinner_heartbeat"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../../pipeline/networking/errors"
require_relative "../../../pipeline/rendering/errors"
require_relative "../../../pipeline/runtime/discovery"
require_relative "../../../pipeline/runtime/engine"
require_relative "../../../pipeline/runtime/errors"

module Aethor
  module Interactors
    module Commands
      module Local
        # Forces a full image rebuild (build + up --force-recreate) for one
        # workspace app service regardless of Gemfile state. Requires a service alias
        # via context; a missing alias, unavailable runtime, stopped stack, or unknown
        # compose service all hard-fail.
        class Rebuild < ::Aethor::Interactors::Base
          include Interactors::Concerns::HoldsWorkspaceLock
          include Interactors::Concerns::SpinnerHeartbeat

          SCOPE = "interactors.commands.local.rebuild"
          PROVISION_ACTIONS = %i[build up].freeze

          def call
            check_rebuildable
            holding_workspace(workspace_claims.start(service:)) { rebuild }
          end

          private

          def check_rebuildable
            check_service
            check_available
            check_running
            check_compose_service
          end

          def check_service
            return unless service.empty?

            context.fail!(error: translate(:missing_service_error), message: translate(:missing_service))
          end

          def check_available
            return if Pipeline::Runtime::PlatformStack.available?

            msg = translate(:unavailable)
            context.fail!(error: msg, message: msg)
          end

          def check_running
            return if Pipeline::Runtime::PlatformStack.running?

            msg = translate(:not_running)
            context.fail!(error: msg, message: msg)
          end

          def check_compose_service
            return if service_listed?

            context.fail!(
              error: translate(:missing_compose_service_error, service: service),
              message: translate(:missing_compose_service, service: service),
            )
          end

          def service_listed?
            return false unless compose_path.file?

            listed_services.include?(service)
          rescue Psych::SyntaxError
            false
          end

          def listed_services
            document = YAML.safe_load_file(compose_path.to_s) || {}
            (document["services"] || {}).keys.map(&:to_s)
          end

          def compose_path
            @compose_path ||= Pipeline::Runtime::Discovery.default_compose_path
          end

          def rebuild
            label = translate(:rebuilding, service: service)
            spin(label) { |spinner| finish_rebuild(spinner, label) }
          end

          def finish_rebuild(spinner, label)
            ok = with_spinner_heartbeat(spinner, label) { provision }
            spinner.conclude(ok, translate(ok ? :rebuilt : :failed, service: service), failure: :error)
            fail_reported(translate(:failed_error, service: service)) unless ok
          end

          def provision
            PROVISION_ACTIONS.all? { |action| execute(action) }
          rescue Pipeline::Runtime::RuntimeError,
                 Pipeline::Networking::NetworkingError,
                 Pipeline::Rendering::RenderError
            false
          end

          def execute(action)
            Pipeline::Runtime::Engine.execute_defaults(action:, services: [service]).success
          end

          def service
            context.service.to_s
          end
        end
      end
    end
  end
end
