# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../concerns/compose_artifact"

module Aethor
  module Interactors
    module Commands
      module Local
        # Streams or dumps read-only compose logs for the on-disk platform artifact.
        #
        # Unlike lifecycle local runtime actions, never renders a missing compose file. A
        # missing artifact warns and succeeds; unavailable runtime or compose
        # failure fails. Follow mode streams via the child process (no captured
        # stdout); dump mode prints captured output like {StatusStack}.
        class Logs < ::Aethor::Interactors::Base
          include Interactors::Concerns::ComposeArtifact

          SCOPE = "interactors.commands.local.logs"
          SYMBOL_HANDLERS = {
            unavailable: :fail_unavailable,
            missing: :announce_missing,
            failed: :fail_logs,
          }.freeze

          def call
            handle(Pipeline::Runtime::PlatformStack.logs(service: service, mode: follow? ? :follow : :snapshot))
          end

          private

          def service
            context.service
          end

          def follow?
            context.follow != false
          end

          def handle(outcome)
            return print_logs(outcome.last) if outcome.is_a?(Array)

            __send__(SYMBOL_HANDLERS.fetch(outcome, :fail_logs))
          end

          def print_logs(output)
            return if follow?

            say_status(:ok, translate(:header, name: Pipeline::Runtime::PlatformStack.runtime_name), :green)
            say(output)
          end

          def fail_logs
            say_status(:error, translate(:failed), :red)
            fail_reported(translate(:fail_error))
          end
        end
      end
    end
  end
end
