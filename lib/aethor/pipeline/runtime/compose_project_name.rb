# frozen_string_literal: true

require_relative "../pack/workspace/namespace"
require_relative "discovery"

module Aethor
  module Pipeline
    module Runtime
      # Resolves the Compose project name for Aethor-managed stack artifacts.
      module ComposeProjectName
        module_function

        # @param artifact_path [String, Pathname, nil]
        # @return [String, nil] workspace namespace for the platform compose file
        def for(artifact_path)
          return nil unless platform_compose?(artifact_path)

          Pack::Workspace::Namespace.current
        end

        # @param artifact_path [String, Pathname, nil]
        # @return [String]
        def expanded_path(artifact_path)
          File.expand_path(Array(artifact_path).fetch(0) { Discovery.default_compose_path })
        end

        # @param artifact_path [String, Pathname, nil]
        # @return [Boolean]
        def platform_compose?(artifact_path)
          expanded_path(artifact_path) == File.expand_path(Discovery.default_compose_path)
        end
      end
    end
  end
end
