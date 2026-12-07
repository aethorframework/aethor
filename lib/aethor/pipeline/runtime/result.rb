# frozen_string_literal: true

module Aethor
  module Pipeline
    module Runtime
      # Result of a runtime execute action.
      ExecuteResult = Data.define(:success, :action, :runtime_id)
      # Result of a runtime status query.
      StatusResult = Data.define(:success, :output, :runtime_id)
      # Result of a runtime logs query.
      LogsResult = Data.define(:success, :output, :runtime_id)

      # Diagnostic result for runtime CLI / engine / compose plugin presence.
      AvailabilityResult = Data.define(:available, :reason, :message, :resolution) do
        # @return [Boolean]
        def available?
          available
        end

        class << self
          # @return [AvailabilityResult]
          def ok
            new(available: true, reason: :ok, message: nil, resolution: nil)
          end

          # @param reason [Symbol]
          # @param message [String]
          # @param resolution [String]
          # @return [AvailabilityResult]
          def unavailable(reason:, message:, resolution:)
            new(available: false, reason:, message:, resolution:)
          end
        end
      end
    end
  end
end
