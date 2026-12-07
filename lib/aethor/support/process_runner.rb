# frozen_string_literal: true

require "open3"
require_relative "interactive_console"
require_relative "kit"
require_relative "timed_capture"
require_relative "verbosity"

module Aethor
  module Support
    # Runs external commands silently by default, or with live output when verbose.
    # {.stream} always attaches stdio (e.g. compose logs --follow).
    #
    # Spawns under +Bundler.with_unbundled_env+ when Bundler is loaded so Aethor's
    # +BUNDLE_GEMFILE+ / +RUBYOPT+ do not leak into project +bin/setup+ / runtime managers /
    # package-manager children.
    class ProcessRunner
      # Result of a captured process invocation.
      CaptureResult = Data.define(:success, :stdout, :stderr)

      # Command argv + optional working directory / env for Open3 / Kernel.system.
      Invocation = Data.define(:command, :args, :chdir, :env) do
        class << self
          # @param argv [Array<String>] command followed by its arguments
          # @param chdir [String, nil]
          # @param env [Hash] stringified before use
          # @return [Invocation]
          def from(argv, chdir: nil, env: {})
            command, *args = argv
            new(command:, args:, chdir:, env: env.to_h.transform_keys(&:to_s).transform_values(&:to_s))
          end
        end

        # @return [Boolean] Kernel.system result with stdio attached
        def stream
          Kernel.system(*spawn_arguments, **open3_options)
        end

        # With +seconds+ the child is killed when time runs out (see {TimedCapture}).
        #
        # @param seconds [Numeric, nil]
        # @return [Array(String, String, Boolean)] stdout, stderr, success
        def capture_output(seconds = nil)
          return TimedCapture.new(seconds).call(spawn_arguments, open3_options) if seconds

          stdout, stderr, status = Open3.capture3(*spawn_arguments, **open3_options)
          [stdout, stderr, status.success?]
        end

        private

        # @return [Hash] options suitable for Open3 / Kernel.system
        def open3_options
          chdir ? { chdir: chdir } : {}
        end

        # @return [Array] optional leading env hash, command and arguments
        def spawn_arguments
          [*(env.empty? ? [] : [env]), command, *args]
        end
      end

      class << self
        # @param argv [Array<String>] command followed by its arguments
        # @param options [Hash] optional +:chdir+ and +:env+
        # @return [Boolean]
        def call(*argv, **)
          invocation = Invocation.from(argv, **)
          with_unbundled_env do
            Verbosity.enabled? ? invocation.stream : run_silent(invocation)
          end
        end

        # Always attaches stdin/stdout/stderr via +Kernel.system+ (ignores verbosity).
        #
        # @param argv [Array<String>] command followed by its arguments
        # @param options [Hash] optional +:chdir+ and +:env+
        # @return [Boolean]
        def stream(*argv, **)
          invocation = Invocation.from(argv, **)
          with_unbundled_env { invocation.stream }
        end

        # Runs a command with stdin/stdout/stderr attached for password prompts.
        #
        # @param argv [Array<String>] command followed by its arguments
        # @param options [Hash] optional +:chdir+, +:preamble+, +:env+
        # @return [Boolean]
        def call_interactive(*argv, **options)
          invocation = Invocation.from(argv, **options.slice(:chdir, :env))
          with_unbundled_env { run_interactive(invocation, preamble: options[:preamble]) }
        end

        # Replaces the current process (never returns on success).
        # Runs under +Bundler.with_unbundled_env+ when Bundler is loaded.
        #
        # @param argv [Array<String>] command followed by its arguments
        # @return [void]
        def exec(*argv)
          with_unbundled_env { Kernel.exec(*argv) }
        end

        # With +timeout+ (seconds) the child is killed when time runs out, and the result is
        # unsuccessful with +stderr+ ending in "timed out".
        #
        # @param argv [Array<String>] command followed by its arguments
        # @param timeout [Numeric, nil]
        # @param options [Hash] optional +:chdir+ and +:env+
        # @return [CaptureResult]
        def capture(*argv, timeout: nil, **)
          invocation = Invocation.from(argv, **)
          with_unbundled_env do
            stdout, stderr, success = invocation.capture_output(timeout)
            CaptureResult.new(success:, stdout:, stderr:)
          end
        end

        private

        def with_unbundled_env(&block)
          # Partial Bundler (bundler/setup without a Gemfile) defines the module
          # without +with_unbundled_env+ — skip scrubbing in that case.
          return yield unless defined?(Bundler) && Bundler.singleton_methods.include?(:with_unbundled_env)

          Bundler.with_unbundled_env(&block)
        end

        def run_silent(invocation)
          _stdout, stderr, success = invocation.capture_output
          return true if success

          AethorKit::FailureOutput.report(stderr)
          false
        end

        def run_interactive(invocation, preamble:)
          return run_silent(invocation) unless interactive_tty?

          InteractiveConsole.around(preamble: preamble) do
            invocation.stream
          end
        end

        def interactive_tty?
          $stdin.tty? && $stdout.tty?
        end
      end
    end
  end
end
