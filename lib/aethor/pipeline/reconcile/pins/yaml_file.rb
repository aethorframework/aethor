# frozen_string_literal: true

require "fileutils"
require "yaml"

require_relative "../errors"

module Aethor
  module Pipeline
    module Reconcile
      module Pins
        # YAML persistence for pin documents.
        module YamlFile
          module_function

          # @param path [String]
          # @param label [String] used in parse error messages
          # @return [Hash] parsed payload, +{}+ when the file is absent or empty
          # @raise [Error] on invalid YAML
          def read(path, label)
            return {} unless File.file?(path)

            YAML.safe_load_file(path, aliases: true) || {}
          rescue Psych::Exception => error
            raise Error, ["invalid #{label} at #{path}: #{error.message}"]
          end

          # @param path [String]
          # @param payload [Hash]
          # @return [void]
          def write(path, payload)
            FileUtils.mkdir_p(File.dirname(path))
            File.write(path, YAML.dump(payload))
          end
        end
      end
    end
  end
end
