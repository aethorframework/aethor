# frozen_string_literal: true

require "pathname"

require_relative "../../adapters/hooks"
require_relative "../../support/process_runner"
require_relative "../../support/verbosity"
require_relative "errors"
require_relative "compose_file_args"
require_relative "compose_start_plan"
require_relative "requests"
require_relative "start_report"
require_relative "result"
require_relative "schema"

module Aethor
  module Pipeline
    module Runtime
      # Compose CLI execution for a runtime adapter instance (ISP: compose ops).
      class ComposeCommands
        ACTION_ARGS = {
          up: [
            "up", "-d", "--build", "--wait",
            "--wait-timeout", Schema::COMPOSE_UP_WAIT_TIMEOUT_SECONDS.to_s,
          ].freeze,
          down: %w[down --remove-orphans],
          stop: %w[stop],
          restart: %w[restart],
          remove: %w[rm --stop --force],
          build: %w[build],
        }.freeze

        # +ExecuteRequest+ argv builder keyed by +Verbosity.enabled?+.
        ARGV_BUILDERS = { true => :process_argv, false => :quiet_process_argv }.freeze

        QUIET_PROGRESS = Schema::COMPOSE_QUIET_PROGRESS
        QUIET_UP_FLAGS = Schema::COMPOSE_QUIET_UP_FLAGS

        # @param adapter [Adapter]
        def initialize(adapter)
          @adapter = adapter
          @runtime_id = adapter.runtime_id
        end

        # +up+ first leaves out the services whose image is unavailable (and their dependents),
        # so the rest still start; see {ComposeStartPlan} and {StartReport}.
        #
        # @param request [ExecuteRequest]
        # @return [ExecuteResult]
        def execute(request)
          action = request.action
          validate_action(action)
          return run(request) unless action == :up

          start(request)
        end

        # @param request [StatusRequest]
        # @return [StatusResult]
        def status(request)
          result = Support::ProcessRunner.capture(*compose_command, *request.status_cli_args)

          StatusResult.new(success: result.success, output: result.stdout, runtime_id:)
        end

        # @param request [LogsRequest]
        # @return [LogsResult]
        def logs(request)
          args = request.logs_cli_args
          if request.follow?
            success = Support::ProcessRunner.stream(*compose_command, *args)
            return LogsResult.new(success:, output: "", runtime_id:)
          end

          result = Support::ProcessRunner.capture(*compose_command, *args)
          LogsResult.new(success: result.success, output: result.stdout, runtime_id:)
        end

        # @param request [ExecRequest]
        # @return [ExecuteResult]
        def exec(request)
          success = ready?(request) && Support::ProcessRunner.public_send(
            request.runner_method,
            *compose_command,
            *request.exec_cli_args,
          )

          ExecuteResult.new(success:, action: :exec, runtime_id:)
        end

        private

        attr_reader :adapter, :runtime_id

        def start(request)
          registry = Aethor::Adapters::Hooks.call(adapter.class, :image_registry)
          plan = ComposeStartPlan.new(compose_command, request.artifact_path, registry:).call(request.services)
          StartReport.record(plan.skipped)
          return ExecuteResult.new(success: false, action: :up, runtime_id:) if plan.empty?

          run(plan.restrict(request))
        end

        def ready?(request)
          args = request.ready_cli_args
          args.empty? || Support::ProcessRunner.call(*compose_command, *args)
        end

        def run(request)
          success = Support::ProcessRunner.call(
            *compose_command,
            *request.public_send(ARGV_BUILDERS.fetch(Support::Verbosity.enabled?), fixed_args: ACTION_ARGS),
          )

          ExecuteResult.new(success:, action: request.action, runtime_id:)
        end

        def compose_command
          adapter.__send__(:compose_command)
        end

        def validate_action(action)
          return if Schema::ACTIONS.include?(action.to_sym)

          raise RuntimeError, ["unknown runtime action #{action}"]
        end
      end
    end
  end
end
