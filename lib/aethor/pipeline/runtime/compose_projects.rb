# frozen_string_literal: true

require_relative "../../support/process_runner"

module Aethor
  module Pipeline
    module Runtime
      # The Compose projects of a runtime adapter, for the stacks a workspace left under a former
      # +metadata.name+ and what they leave behind. Extended by {Adapter}; the class that extends it answers
      # +compose_cli+ and +cli_name+. A runtime that cannot tell lists none.
      module ComposeProjects
        # The Compose projects whose containers a Compose file started: the workspace's own, and the one it
        # had under a former name.
        #
        # @param _config_file [String] absolute path of the Compose file
        # @return [Array<String>]
        def projects_of(_config_file)
          []
        end

        # The containers a Compose file started that are not on its network, or are on a network that does
        # not exist: they cannot start again until they are removed.
        #
        # @param _config_file [String] absolute path of the Compose file
        # @param _network [String] the network of the stack
        # @return [Array<String>] their names
        def detached_containers(_config_file, _network)
          []
        end

        # The images the stack built for this product root under another workspace name.
        #
        # @param _owner [Hash] +root:+ the product root ({Rendering::Schema::ROOT_LABEL}) and +name:+ the
        #   current workspace name ({Rendering::Schema::NAME_LABEL})
        # @return [Array<String>] their references (+repository:tag+)
        def leftover_images(**_owner)
          []
        end

        # @param _project [String]
        # @return [Array<String>] the names of the volumes of a Compose project
        def project_volumes(_project)
          []
        end

        # @param volumes [Array<String>]
        # @return [Array<String>] the command line that deletes them, for the user to run
        def remove_volumes_command(volumes)
          [cli_name, "volume", "rm", *volumes]
        end

        # @param references [Array<String>]
        # @return [Boolean]
        def remove_images(references)
          Support::ProcessRunner.capture(cli_name, "image", "rm", *references).success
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
