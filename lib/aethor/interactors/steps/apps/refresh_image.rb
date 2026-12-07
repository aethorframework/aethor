# frozen_string_literal: true

require "yaml"

require_relative "../../base"
require_relative "../../concerns/spinner_heartbeat"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../../pipeline/networking/errors"
require_relative "../../../pipeline/rendering/errors"
require_relative "../../../pipeline/runtime/discovery"
require_relative "../../../pipeline/runtime/engine"
require_relative "../../../pipeline/runtime/errors"

module Aethor
  module Interactors
    module Steps
      module Apps
        # Rebuilds one Compose app service after a Gemfile change so image gems match.
        class RefreshImage < Base
          include Interactors::Concerns::SpinnerHeartbeat

          SCOPE = "interactors.steps.apps.refresh_image"
          PROVISION_ACTIONS = %i[build up].freeze
          SKIP_KEYS = {
            dry_run: :would_refresh,
            unavailable: :unavailable,
            not_running: :not_running,
            missing_service: :missing_service,
          }.freeze

          def call
            reason = skip_reason
            return if reason == :unchanged
            return announce(SKIP_KEYS.fetch(reason)) if reason

            rebuild
          end

          private

          def skip_reason
            return :unchanged unless context.gemfile_changed
            return :dry_run if dry_run?
            return :unavailable unless Pipeline::Runtime::PlatformStack.available?
            return :not_running unless Pipeline::Runtime::PlatformStack.running?

            missing_service_reason
          end

          def missing_service_reason
            service_listed? ? nil : :missing_service
          end

          def dry_run?
            options[:dry_run]
          end

          def service_listed?
            return false if service.empty?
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

          def announce(key)
            say_status(:warn, translate(key, service: service), :yellow)
          end

          def service
            context.service.to_s
          end
        end
      end
    end
  end
end
