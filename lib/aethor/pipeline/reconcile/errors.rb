# frozen_string_literal: true

module Aethor
  module Pipeline
    module Reconcile
      # Raised when a reconcile target or plan input is invalid.
      class ValidationError < StandardError
        # @return [Array<String>]
        attr_reader :messages

        class << self
          # @param name [String] configuration name
          # @return [ValidationError]
          def unsupported_configuration(name)
            new([I18n.t("pipeline.pack.errors.unsupported_configuration", name:)])
          end
        end

        # @param messages [Array<String>, String]
        def initialize(messages)
          @messages = Array(messages)
          super(@messages.join("; "))
        end
      end

      # Raised when observe/plan/apply fails for a resource.
      class Error < StandardError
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
