# frozen_string_literal: true

require_relative "../../pipeline/runtime/adapter"
require_relative "compose_config_hashes"
require_relative "../../support/process_runner"
require_relative "docker_hub"

module Aethor
  module Adapters
    module Runtime
      # Docker runtime adapter; engine + compose availability live in nested dependents.
      class Docker < Pipeline::Runtime::Adapter
        extend ComposeConfigHashes

        class << self
          # @return [Symbol]
          def runtime_id
            :docker
          end

          # @return [Array<String>] the Compose command line of the runtime
          def compose_cli
            %w[docker compose]
          end

          # @return [String]
          def cli_name
            "docker"
          end

          # @return [Array<Class>]
          def dependents
            [Engine, Compose]
          end

          # @param config_file [String]
          # @return [Array<String>]
          def projects_of(config_file)
            ComposeProjects.of(config_file)
          end

          # @param config_file [String]
          # @param network [String]
          # @return [Array<String>]
          def detached_containers(config_file, network)
            ComposeProjects.detached_containers(config_file, network)
          end

          # @param owner [Hash] +root:+ and +name:+
          # @return [Array<String>]
          def leftover_images(**owner)
            ComposeProjects.leftover_images(**owner)
          end

          # @param project [String]
          # @return [Array<String>]
          def project_volumes(project)
            ComposeProjects.project_volumes(project)
          end

          # @return [Class] the engine aethor installs and starts ({DockerEngine})
          def engine
            DockerEngine
          end

          # @return [String, nil] the socket of the active Docker context
          def socket
            ContextSocket.resolve
          end

          # Best-effort prune of the BuildKit cache (unused cache only).
          #
          # @return [Symbol]
          def prune_build_cache
            Support::ProcessRunner.call(cli_name, "builder", "prune", "-f") ? :pruned : :failed
          end

          # Removes the Buildx history records of the workspace's apps only ({BuildHistoryPruner}).
          #
          # @return [Symbol]
          def prune_build_history
            BuildHistoryPruner.prune(runtime_name: cli_name)
          end

          # @return [Array<String>] the Compose specification's names and Docker's older ones
          def compose_files
            [*Pipeline::Runtime::HostHooks::COMPOSE_FILES, "docker-compose.yml", "docker-compose.yaml"]
          end

          # @return [Pipeline::Runtime::ImageRegistry]
          def image_registry
            DockerHub::REGISTRY
          end
        end

        private

        # @return [Array<String>]
        def compose_command
          self.class.compose_cli
        end
      end
    end
  end
end

require_relative "docker/engine"
require_relative "docker/compose"
require_relative "docker/compose_projects"
require_relative "docker/context_socket"
require_relative "docker/docker_engine"
require_relative "docker/build_history_pruner"
