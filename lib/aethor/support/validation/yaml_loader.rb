# frozen_string_literal: true

require "yaml"

module Aethor
  module Support
    module Validation
      # Shared YAML file loading for platform configuration parsers.
      module YamlLoader
        module_function

        # @param path [String]
        # @return [Hash]
        # @raise [Errno::ENOENT]
        def read(path)
          raise Errno::ENOENT, path unless File.file?(path)

          YAML.safe_load_file(path, symbolize_names: true) || {}
        end
      end
    end
  end
end
