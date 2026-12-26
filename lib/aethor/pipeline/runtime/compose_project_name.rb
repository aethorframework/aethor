# frozen_string_literal: true

require "yaml"

require_relative "../pack/workspace/namespace"
require_relative "discovery"
require_relative "errors"

module Aethor
  module Pipeline
    module Runtime
      # Resolves the Compose project name for Aethor-managed stack artifacts.
      #
      # The project of the platform stack is the +name:+ the Compose file was rendered with, so every
      # Compose call of a run agrees with the network and the names in that file, even when workspace.yml
      # changes while the run goes on. Before the file exists, it is +metadata.name+ of workspace.yml.
      module ComposeProjectName
        SCOPE = "pipeline.runtime.compose_project_name"

        module_function

        # @param artifact_path [String, Pathname, nil]
        # @return [String, nil] workspace namespace for the platform compose file
        def for(artifact_path)
          return nil unless platform_compose?(artifact_path)

          rendered(artifact_path) || Pack::Workspace::Namespace.current
        end

        # Stops a run whose workspace.yml was renamed after the stack was rendered: starting it would mix
        # the stack of one name with the files of the other.
        #
        # @param artifact_path [String, Pathname, nil]
        # @return [void]
        # @raise [WorkspaceRenamedError] when +metadata.name+ differs from the rendered name
        def ensure_current!(artifact_path = nil)
          from = rendered(artifact_path)
          to = Pack::Workspace::Namespace.current
          return unless from && from != to

          raise WorkspaceRenamedError, I18n.t("#{SCOPE}.changed", from:, to:)
        end

        # @param artifact_path [String, Pathname, nil]
        # @return [String, nil] the +name:+ of the rendered Compose file, when it has one
        def rendered(artifact_path)
          path = expanded_path(artifact_path)
          return unless File.file?(path)

          name = YAML.safe_load_file(path, permitted_classes: [], aliases: true)&.fetch("name", nil).to_s.strip
          name unless name.empty?
        rescue Psych::Exception
          nil
        end

        # @param artifact_path [String, Pathname, nil]
        # @return [String]
        def expanded_path(artifact_path)
          File.expand_path(Array(artifact_path).fetch(0) { Discovery.default_compose_path })
        end

        # A Compose file named outside a product pack is no workspace's stack (an extension's own project, such as
        # an entry in front of several stacks): without a pack there is no stack to compare it with.
        #
        # @param artifact_path [String, Pathname, nil]
        # @return [Boolean]
        # @raise [Pack::ValidationError] when no file is named and there is no product pack
        def platform_compose?(artifact_path)
          expanded_path(artifact_path) == File.expand_path(Discovery.default_compose_path)
        rescue Pack::ValidationError
          raise unless artifact_path

          false
        end
      end
    end
  end
end
