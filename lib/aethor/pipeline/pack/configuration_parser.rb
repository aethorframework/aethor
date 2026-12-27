# frozen_string_literal: true

require_relative "../../support/validation/yaml_loader"
require_relative "errors"
require_relative "local_configuration"

module Aethor
  module Pipeline
    module Pack
      # Loads and validates one pack configuration YAML file.
      #
      # The file location selects the contract: +local.yml+ uses {LocalConfiguration}; a file in
      # the directory of an extension kind uses that kind's contract.
      class ConfigurationParser
        class << self
          # @param path [String]
          # @param kind [Extensions::ConfigurationKind, nil] nil for +local.yml+
          # @return [Object] the built document
          # @raise [ValidationError]
          def load(path, kind: nil)
            new(path, kind:).load
          end

          # The local configuration from its raw document ({LocalSource}).
          #
          # @param raw [Object]
          # @return [ConfigurationDocument]
          # @raise [ValidationError]
          def parse(raw)
            errors = LocalConfiguration.validate(raw)
            raise ValidationError, errors unless errors.empty?

            LocalConfiguration.build(raw)
          end
        end

        # @param path [String]
        # @param kind [Extensions::ConfigurationKind, nil]
        def initialize(path, kind: nil)
          @path = path
          @contract = kind ? kind.contract : LocalConfiguration
        end

        # @return [Object]
        # @raise [ValidationError]
        def load
          raw = Support::Validation::YamlLoader.read(@path)
          errors = @contract.validate(raw)
          raise ValidationError, errors unless errors.empty?

          @contract.build(raw)
        end
      end
    end
  end
end
