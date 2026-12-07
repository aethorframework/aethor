# frozen_string_literal: true

require_relative "../guidance"

module Aethor
  module Presenters
    module Guidance
      # Canonical operator remediations for platform stack readiness.
      #
      # Shared by init next-steps and doctor compose findings so
      # engine-unavailable vs stack-not-running stay aligned on +aethor up+.
      class Stack
        include Guidance

        SCOPE = "presenters.guidance.stack"
        NEXT_BY_AVAILABILITY = {
          false => :next_engine_unavailable,
          true => :next_stack_not_running,
        }.freeze

        class << self
          # @return [String]
          def deferred_message
            translate(:deferred)
          end

          # @param available [Boolean] whether the configured runtime engine is reachable
          # @return [String]
          def next_steps(available:)
            translate(NEXT_BY_AVAILABILITY.fetch(available))
          end
        end
      end
    end
  end
end
