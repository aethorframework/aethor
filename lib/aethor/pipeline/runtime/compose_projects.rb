# frozen_string_literal: true

require_relative "../../support/process_runner"

module Aethor
  module Pipeline
    module Runtime
      # The Compose projects of a runtime adapter, for the stacks a workspace left under a former
      # +metadata.name+. Extended by {Adapter}; the class that extends it answers +compose_cli+.
      module ComposeProjects
        # The Compose projects whose containers a Compose file started: the workspace's own, and the one it
        # had under a former name. A runtime that cannot tell lists none.
        #
        # @param _config_file [String] absolute path of the Compose file
        # @return [Array<String>]
        def projects_of(_config_file)
          []
        end

        # Stops and removes the containers and networks of a Compose project; its volumes stay.
        #
        # @param project [String]
        # @return [Boolean]
        def retire(project)
          Support::ProcessRunner.capture(*retire_command(project)).success
        end

        # @param project [String]
        # @return [Array<String>] the command line {#retire} runs
        def retire_command(project)
          [*compose_cli, "-p", project, "down"]
        end
      end
    end
  end
end
