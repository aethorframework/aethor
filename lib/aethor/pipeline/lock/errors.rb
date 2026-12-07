# frozen_string_literal: true

module Aethor
  module Pipeline
    module Lock
      # Raised when aethor.lock validation fails.
      class ValidationError < StandardError
        # @return [Array<String>]
        attr_reader :messages

        # @param messages [Array<String>, String]
        def initialize(messages)
          @messages = Array(messages)
          super(@messages.join("; "))
        end
      end

      # Raised when the resolved platform state drifts from the lock file.
      class DriftError < StandardError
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
