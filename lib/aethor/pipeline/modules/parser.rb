# frozen_string_literal: true

require "yaml"

require_relative "../../support/validation/yaml_loader"
require_relative "schema"
require_relative "document"
require_relative "validator"
require_relative "errors"

module Aethor
  module Pipeline
    module Modules
      # Loads and validates module manifests into a {Document}.
      class Parser
        class << self
          # @param module_name [String]
          # @param root [String]
          # @return [Document]
          # @raise [ValidationError]
          def load(module_name, root: Schema::MODULES_ROOT)
            new(manifest_path(module_name, root), root:).load
          end

          # @param module_name [String]
          # @param root [String]
          # @return [String]
          def manifest_path(module_name, root = Schema::MODULES_ROOT)
            File.join(root, module_name.to_s, Schema::MANIFEST_FILENAME)
          end
        end

        # @param path [String]
        # @param root [String]
        def initialize(path, root: Schema::MODULES_ROOT)
          @path = path
          @root = root
        end

        # @return [Document]
        # @raise [ValidationError]
        def load
          raw = read_raw
          errors = Validator.validate(raw, root:)
          raise ValidationError, errors unless errors.empty?

          Document.build(raw, root_path: File.dirname(path))
        end

        private

        attr_reader :path, :root

        def read_raw
          Support::Validation::YamlLoader.read(path)
        end
      end
    end
  end
end
