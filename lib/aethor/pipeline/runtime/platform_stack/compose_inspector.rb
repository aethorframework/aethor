# frozen_string_literal: true

require_relative "../discovery"
require_relative "../registry"
require_relative "runtime_probe"

module Aethor
  module Pipeline
    module Runtime
      class PlatformStack
        # Read-only and exec access to the on-disk platform compose artifact (no render).
        module ComposeInspector
          UP_STATUS = /\b(Up|running)\b/i

          class << self
            # @return [String]
            def compose_path
              Aethor::Pipeline::Runtime::Discovery.default_compose_path.to_s
            end

            # @yieldreturn [Object]
            # @return [Symbol, Object] +:unavailable+, +:missing+, or the block result
            def with_artifact
              RuntimeProbe.with_available_runtime do
                File.file?(compose_path) ? yield : :missing
              end
            end

            # True when the default compose artifact exists and reports a running service.
            # Does not render a missing artifact (unlike Engine.status_defaults).
            #
            # @return [Boolean]
            def running?
              outcome = status
              outcome.is_a?(Array) && services_up?(outcome.last)
            end

            # @param service [String, nil]
            # @param output [Symbol, nil] +:json+ for machine-readable output; nil for compose's own table
            # @return [Symbol, Array(Symbol, String)] +:unavailable+, +:missing+, +:failed+,
            #   or +[:ok, output]+
            def status(service: nil, output: nil)
              with_artifact do
                result = Aethor::Pipeline::Runtime::Registry.call(
                  RuntimeProbe.runtime_id,
                  Aethor::Pipeline::Runtime::StatusRequest.new(artifact_path: compose_path, service:, output:),
                )
                registry_outcome(result) { |success| [:ok, success.output.to_s] }
              end
            end

            # @param service [String, nil]
            # @param mode [Symbol] +:follow+ streams, +:snapshot+ prints once
            # @return [Symbol, Array(Symbol, String)] +:unavailable+, +:missing+, +:failed+,
            #   or +[:ok, output]+ (follow streams via the child; output is empty)
            def logs(service: nil, mode: :follow)
              with_artifact do
                result = Aethor::Pipeline::Runtime::Registry.call(
                  RuntimeProbe.runtime_id,
                  Aethor::Pipeline::Runtime::LogsRequest.new(artifact_path: compose_path, service:, mode:),
                )
                registry_outcome(result) { |success| [:ok, success.output.to_s] }
              end
            end

            # Non-interactive compose exec (+-T+). Always streams child stdio.
            #
            # @param service [String]
            # @param command [Array<String>, String]
            # @return [Symbol] +:unavailable+, +:missing+, +:failed+, or +:ok+
            def exec(service:, command:)
              run_exec(mode: :stream, service:, command:)
            end

            # Interactive compose exec (TTY allocated; no +-T+). Always streams child stdio.
            #
            # @param service [String]
            # @param command [Array<String>, String]
            # @return [Symbol] +:unavailable+, +:missing+, +:failed+, or +:ok+
            def shell(service:, command:)
              run_exec(mode: :tty, service:, command:)
            end

            private

            # @param result [#success, nil] registry result
            # @return [Symbol, Object] +:failed+ unless successful, else the block result
            def registry_outcome(result)
              result&.success ? yield(result) : :failed
            end

            # @param mode [Symbol] +:stream+ for exec, +:tty+ for shell
            # @param request [Hash] +:service+ and +:command+
            # @return [Symbol]
            def run_exec(mode:, **request)
              with_artifact do
                result = Aethor::Pipeline::Runtime::Registry.call(
                  RuntimeProbe.runtime_id,
                  Aethor::Pipeline::Runtime::ExecRequest.new(artifact_path: compose_path, mode:, **request),
                )
                registry_outcome(result) { :ok }
              end
            end

            def services_up?(output)
              output.to_s.lines.any? { |line| line.match?(UP_STATUS) }
            end
          end
        end
      end
    end
  end
end
