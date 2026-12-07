# frozen_string_literal: true

module Aethor
  module Pipeline
    module Resolution
      # Raised when configuration cannot be resolved into a platform definition.
      class ResolutionError < StandardError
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
