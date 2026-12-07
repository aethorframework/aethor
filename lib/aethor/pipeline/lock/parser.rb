# frozen_string_literal: true

require "yaml"

require_relative "../../support/validation/yaml_loader"
require_relative "document"
require_relative "errors"
require_relative "schema"
require_relative "validator"

module Aethor
  module Pipeline
    module Lock
      # Loads and validates aethor.lock into a {Document}.
      class Parser
        class << self
          # @param path [String]
          # @return [Document]
          # @raise [ValidationError]
          def load(path = Schema.path)
            new(path).load
          end
        end

        # @param path [String]
        def initialize(path = Schema.path)
          @path = path
        end

        # @return [Document]
        # @raise [ValidationError]
        def load
          raw = read_raw
          errors = Validator.validate(raw)
          raise ValidationError, errors unless errors.empty?

          Document.build(raw)
        end

        private

        attr_reader :path

        # @return [Hash]
        def read_raw
          Support::Validation::YamlLoader.read(path)
        end
      end
    end
  end
end
