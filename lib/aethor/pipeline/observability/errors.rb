# frozen_string_literal: true

module Aethor
  module Pipeline
    module Observability
      # Raised when observability validation or wiring fails.
      class ObservabilityError < StandardError
        # @return [Array<String>]
        attr_reader :messages

        # @param messages [Array<String>, String]
        def initialize(messages)
          @messages = Array(messages)
          super(@messages.join("; "))
        end
      end
    end
  end
end
