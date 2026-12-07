# frozen_string_literal: true

module Aethor
  module Pipeline
    module Runtime
      # Raised when runtime execution fails.
      class RuntimeError < StandardError
        # @param messages [Array<String>]
        def initialize(messages)
          @messages = Array(messages)
          super(@messages.join("; "))
        end

        # @return [Array<String>]
        attr_reader :messages
      end
    end
  end
end
