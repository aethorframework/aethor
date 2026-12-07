# frozen_string_literal: true

require_relative "parser"

module Aethor
  module Pipeline
    module Pack
      module Workspace
        # Resolves the workspace namespace from +metadata.name+ for Compose/Docker naming.
        #
        # Used as the Compose project name (+name:+ / +-p+) and the Docker network
        # +name:+ (compose attach key remains +platform+).
        module Namespace
          module_function

          # @param path [String] workspace YAML path
          # @return [String]
          # @raise [ValidationError]
          def current(path = Schema.config_path)
            name = Parser.load(path).metadata.name.to_s.strip
            raise ValidationError, ["workspace metadata.name must be present"] if name.empty?

            name
          end
        end
      end
    end
  end
end
