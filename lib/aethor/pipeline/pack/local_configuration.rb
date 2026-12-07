# frozen_string_literal: true

require_relative "configuration_document"
require_relative "configuration_validator"

module Aethor
  module Pipeline
    module Pack
      # Contract of +local.yml+, with the same shape an extension kind provides:
      # +validate(raw)+ returns messages and +build(raw)+ returns the document.
      module LocalConfiguration
        module_function

        # @param raw [Object]
        # @return [Array<String>]
        def validate(raw)
          ConfigurationValidator.validate(raw)
        end

        # @param raw [Hash]
        # @return [ConfigurationDocument]
        def build(raw)
          ConfigurationDocument.build(raw)
        end
      end
    end
  end
end
