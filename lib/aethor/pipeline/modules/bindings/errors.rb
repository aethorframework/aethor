# frozen_string_literal: true

module Aethor
  module Pipeline
    module Modules
      module Bindings
        # Raised when a binding adapter is missing or rejects a leaf.
        class AdapterError < StandardError
          class << self
            # Runs the block and returns the messages of any {AdapterError} it raises.
            #
            # @return [Array<String>] empty when the block succeeds
            def messages_from
              yield
              []
            rescue self => error
              error.messages
            end
          end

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
