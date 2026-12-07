# frozen_string_literal: true

require_relative "compose_artifact"

module Aethor
  module Interactors
    module Concerns
      # Compose-exec outcome handling for `aethor exec` / `aethor shell` / `aethor debug`.
      #
      # Including classes implement {#invoke_compose}. Missing artifact warns and
      # succeeds; unavailable runtime or exec failure fails.
      module ComposeExec
        include Interactors::Concerns::ComposeArtifact

        SYMBOL_HANDLERS = {
          unavailable: :fail_unavailable,
          missing: :announce_missing,
          failed: :fail_compose,
        }.freeze

        def call
          handle(invoke_compose)
        end

        private

        def service
          context.service
        end

        def command
          context.command
        end

        def handle(outcome)
          return if outcome == :ok

          __send__(SYMBOL_HANDLERS.fetch(outcome, :fail_compose))
        end

        def invoke_compose
          raise(NotImplementedError, "Including classes must implement the #{__method__} method")
        end

        def fail_compose
          say_status(:error, translate(:failed, service: service), :red)
          fail_reported(translate(:fail_error, service: service))
        end
      end
    end
  end
end
