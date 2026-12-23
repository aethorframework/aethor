# frozen_string_literal: true

require_relative "../../../support/process_runner"
require_relative "../../../pipeline/rendering/schema"

module Aethor
  module Adapters
    module Runtime
      class Docker
        # The Compose projects whose containers a Compose file started, from the labels Docker Compose puts
        # on each container: the project, and the files it was started from. Also what a project leaves:
        # containers cut off from their network, images built under another workspace name, volumes.
        module ComposeProjects
          CLI = "docker"
          PROJECT_LABEL = "com.docker.compose.project"
          CONFIG_FILES_LABEL = "com.docker.compose.project.config_files"
          UNTAGGED = "<none>:<none>"

          module_function

          # @param config_file [String] absolute path of the Compose file
          # @return [Array<String>] the projects, each once; none when the engine does not answer
          def of(config_file)
            lines(
              "ps", "--all",
              "--filter", "label=#{CONFIG_FILES_LABEL}=#{config_file}",
              "--format", %({{.Label "#{PROJECT_LABEL}"}})
            ).uniq
          end

          # @param config_file [String] absolute path of the Compose file
          # @param network [String] the network of the stack
          # @return [Array<String>] the containers of the file that are not on +network+ or are on a network
          #   that does not exist; none when the engine does not answer
          def detached_containers(config_file, network)
            ids = lines("ps", "--all", "--quiet", "--filter", "label=#{CONFIG_FILES_LABEL}=#{config_file}")
            return [] if ids.empty?

            existing = lines("network", "ls", "--format", "{{.Name}}")
            lines("inspect", "--format", ContainerNetworks::FORMAT, *ids).filter_map do |line|
              ContainerNetworks.parse(line).detached_name(network, existing)
            end
          end

          # @param root [String] the product root
          # @param name [String] the current workspace name
          # @return [Array<String>] the images built for +root+ under another name
          def leftover_images(root:, name:)
            root_filter = "label=#{Pipeline::Rendering::Schema::ROOT_LABEL}=#{root}"
            current = "label=#{Pipeline::Rendering::Schema::NAME_LABEL}=#{name}"
            images(root_filter) - images(root_filter, current)
          end

          # @param project [String]
          # @return [Array<String>]
          def project_volumes(project)
            lines("volume", "ls", "--quiet", "--filter", "label=#{PROJECT_LABEL}=#{project}")
          end

          # @param filters [Array<String>] +docker image ls+ label filters, all of which must match
          # @return [Array<String>] +repository:tag+ of the tagged images
          def images(*filters)
            args = filters.flat_map { |filter| ["--filter", filter] }
            lines("image", "ls", *args, "--format", "{{.Repository}}:{{.Tag}}") - [UNTAGGED]
          end

          # @param args [Array<String>] arguments of the +docker+ command
          # @return [Array<String>] the non-blank lines it printed; none when it failed
          def lines(*args)
            result = Support::ProcessRunner.capture(CLI, *args)
            result.success ? result.stdout.lines.map(&:strip).reject(&:empty?) : []
          end

          # One line of {ContainerNetworks::FORMAT}: the networks a container is on.
          ContainerNetworks = Data.define(:name, :networks)

          # Reads the networks of a container from +docker inspect+.
          class ContainerNetworks
            # Name, network mode and attached networks of a container, tab separated.
            FORMAT = "{{.Name}}\t{{.HostConfig.NetworkMode}}\t" \
                     "{{range $name, $_ := .NetworkSettings.Networks}}{{$name}} {{end}}"
            # Network modes that name no network of their own.
            BUILTIN_MODES = %w[default bridge host none].freeze

            class << self
              # @param line [String]
              # @return [ContainerNetworks]
              def parse(line)
                name, mode, attached = line.split("\t", 3)
                named_mode = BUILTIN_MODES.include?(mode) || mode.to_s.start_with?("container:") ? [] : [mode]
                new(name: name.to_s.delete_prefix("/"), networks: (named_mode + attached.to_s.split).uniq)
              end
            end

            # @param network [String] the network of the stack
            # @param existing [Array<String>] the networks of the engine
            # @return [String, nil] the name when the container is not on +network+ or its network is gone
            def detached_name(network, existing)
              name unless networks.include?(network) && (networks - existing).empty?
            end
          end
        end
      end
    end
  end
end
