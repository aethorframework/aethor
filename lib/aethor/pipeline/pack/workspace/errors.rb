# frozen_string_literal: true

module Aethor
  module Pipeline
    module Pack
      module Workspace
        # Raised when workspace configuration fails validation.
        class ValidationError < StandardError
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
end
