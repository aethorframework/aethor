# frozen_string_literal: true

module Aethor
  module Workspace
    module Binding
      # Fail-closed Community installation identity / ProductRoot binding errors.
      class InstallationError < StandardError
        # @param messages [Array<String>, String]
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
