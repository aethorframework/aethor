# frozen_string_literal: true

module Aethor
  module Pipeline
    module Pack
      # Raised when pack configuration fails validation or resolution.
      class ValidationError < StandardError
        # @param messages [Array<String>]
        def initialize(messages)
          @messages = Array(messages)
          super(@messages.join("; "))
        end

        # @return [Array<String>]
        attr_reader :messages

        class << self
          # @param name [String] configuration name
          # @return [ValidationError]
          def unsupported_configuration(name)
            new([I18n.t("pipeline.pack.errors.unsupported_configuration", name:)])
          end

          # @param key [Symbol] the error key of a retired pack entry ({Schema::RETIRED_ENTRIES})
          # @param path [String] the entry in the pack
          # @return [String] where its content goes now
          def retired_message(key, path)
            I18n.t("pipeline.pack.errors.#{key}", path:)
          end
        end
      end
    end
  end
end
