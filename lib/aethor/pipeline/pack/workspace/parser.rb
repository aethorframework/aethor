# frozen_string_literal: true

require "yaml"

require_relative "../../../support/validation/yaml_loader"
require_relative "schema"
require_relative "document"
require_relative "validator"
require_relative "errors"

module Aethor
  module Pipeline
    module Pack
      module Workspace
        # Loads and validates workspace YAML into a {Document}.
        class Parser
          class << self
            # @param path [String]
            # @return [Document]
            # @raise [ValidationError]
            def load(path = Schema.config_path)
              new(path).load
            end

            # @param path [String]
            # @return [Document, nil]
            def load_if_valid(path = Schema.config_path)
              new(path).load_if_valid
            end

            # @param path [String]
            # @return [Boolean]
            def valid?(path = Schema.config_path)
              new(path).valid?
            end
          end

          # @param path [String]
          def initialize(path = Schema.config_path)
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

          # @return [Document, nil]
          def load_if_valid
            load
          rescue ValidationError
            nil
          end

          # @return [Boolean]
          def valid?
            errors = Validator.validate(read_raw)
            errors.empty?
          end

          private

          attr_reader :path

          def read_raw
            Support::Validation::YamlLoader.read(path)
          end
        end
      end
    end
  end
end
