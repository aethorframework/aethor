# frozen_string_literal: true

require "pathname"

require_relative "errors"
require_relative "schema"
require_relative "compose_file_args"

module Aethor
  module Pipeline
    module Runtime
      # Parameter object for compose lifecycle actions.
      #
      # +volumes+ is +:keep+ or +:remove+ (for +:purge+: +--volumes+ and +--rmi all+).
      ExecuteRequest = Data.define(:action, :artifact_path, :services, :volumes) do
        def initialize(**attrs)
          fields = { services: [], volumes: :keep }.merge(attrs)
          super(**fields, action: fields.fetch(:action).to_sym, services: Array(fields[:services]))
        end

        # @param adapter_class [Class]
        # @return [ExecuteResult]
        def dispatch(adapter_class)
          adapter_class.execute(self)
        end

        # @param fixed_args [Hash{Symbol => Array<String>}]
        # @return [Array<String>]
        def compose_action_argv(fixed_args:)
          return Schema::COMPOSE_PURGE_ARGV.fetch(volumes) if action == :purge

          fixed_args.fetch(action) do
            raise RuntimeError, ["unknown runtime action #{action}"]
          end
        end

        # @param action_argv [Array<String>]
        # @return [Array<String>]
        def compose_cli_args(action_argv)
          ComposeFileArgs.build(artifact_path:, trailing: [*action_argv, *services])
        end

        # Compose argv for ProcessRunner.
        #
        # @param fixed_args [Hash{Symbol => Array<String>}]
        # @return [Array<String>]
        def process_argv(fixed_args:)
          compose_cli_args(compose_action_argv(fixed_args:))
        end

        # Compose argv for ProcessRunner with quiet progress flags.
        #
        # @param fixed_args [Hash{Symbol => Array<String>}]
        # @return [Array<String>]
        def quiet_process_argv(fixed_args:)
          argv = compose_action_argv(fixed_args:)
          argv = [*argv, *Schema::COMPOSE_QUIET_UP_FLAGS] if action == :up
          prefix = Schema::COMPOSE_QUIET_ACTIONS.include?(action) ? Schema::COMPOSE_QUIET_PROGRESS : []
          [*prefix, *compose_cli_args(argv)]
        end
      end

      # Parameter object for compose status.
      #
      # +output+ is +:json+ to ask compose for machine-readable output, or nil for its own table.
      StatusRequest = Data.define(:artifact_path, :service, :output) do
        def initialize(artifact_path:, service: nil, output: nil)
          super
        end

        # @param adapter_class [Class]
        # @return [StatusResult]
        def dispatch(adapter_class)
          adapter_class.status(self)
        end

        # @return [Array<String>]
        def status_cli_args
          ComposeFileArgs.build(artifact_path:, trailing: ["ps", *output_args, *Array(service).compact])
        end

        private

        # @return [Array<String>]
        def output_args
          output == :json ? %w[--format json] : []
        end
      end

      # Parameter object for compose logs.
      #
      # +mode+ is +:snapshot+ (capture output) or +:follow+ (stream via the child).
      LogsRequest = Data.define(:artifact_path, :service, :mode) do
        def initialize(artifact_path:, service: nil, mode: :snapshot)
          super
        end

        # @param adapter_class [Class]
        # @return [LogsResult]
        def dispatch(adapter_class)
          adapter_class.logs(self)
        end

        # @return [Boolean]
        def follow?
          mode == :follow
        end

        # @return [Array<String>]
        def logs_cli_args
          ComposeFileArgs.build(artifact_path:, trailing: logs_action_argv)
        end

        # @return [Array<String>]
        def logs_action_argv
          args = ["logs"]
          args << "--follow" if follow?
          args << service if service
          args
        end
      end

      # Parameter object for compose exec.
      #
      # +mode+ is +:capture+ (no live stdio), +:stream+ (live stdio, compose +-T+),
      # or +:tty+ (live stdio with a TTY, no +-T+). +wait+ is +:none+, or +:healthy+ to first wait
      # until the service is running and healthy, so the command does not race its entrypoint.
      ExecRequest = Data.define(:artifact_path, :service, :command, :mode, :wait) do
        def initialize(mode: :capture, wait: :none, **rest)
          super
        end

        # @return [Array<String>] starts the service if needed (no build, no recreate) and waits
        #   until it is healthy; empty when +wait+ is +:none+
        def ready_cli_args
          return [] if wait == :none

          ComposeFileArgs.build(
            artifact_path:,
            trailing: [
              "up",
              "-d",
              "--no-build",
              "--no-recreate",
              "--wait",
              "--wait-timeout",
              Schema::COMPOSE_UP_WAIT_TIMEOUT_SECONDS.to_s,
              service,
            ],
          )
        end

        # @param adapter_class [Class]
        # @return [ExecuteResult]
        def dispatch(adapter_class)
          adapter_class.exec(self)
        end

        # @return [Symbol] +:stream+ or +:call+ for {Support::ProcessRunner}
        def runner_method
          mode == :capture ? :call : :stream
        end

        # @return [Array<String>]
        def exec_cli_args
          ComposeFileArgs.build(
            artifact_path:,
            trailing: ["exec", *(["-T"] unless mode == :tty), service, *Array(command)],
          )
        end
      end
    end
  end
end
