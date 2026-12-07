# frozen_string_literal: true

module Aethor
  module Pipeline
    module Networking
      # Raised when networking validation or provisioning fails.
      class NetworkingError < StandardError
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
