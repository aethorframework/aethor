# frozen_string_literal: true

require "pathname"

require_relative "compose_project_name"

module Aethor
  module Pipeline
    module Runtime
      # Builds shared +docker compose -p/-f+ argv prefix for a compose artifact.
      module ComposeFileArgs
        module_function

        # @param artifact_path [String, Pathname]
        # @return [Array<String>]
        def prefix(artifact_path)
          project = ComposeProjectName.for(artifact_path)
          return %W[-p #{project}] if project

          []
        end

        # @param artifact_path [String, Pathname]
        # @param trailing [Array<String>]
        # @return [Array<String>]
        def build(artifact_path:, trailing: [])
          [*prefix(artifact_path), "-f", Pathname(artifact_path).to_s, *trailing]
        end
      end
    end
  end
end
