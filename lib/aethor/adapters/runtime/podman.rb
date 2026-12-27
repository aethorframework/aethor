# frozen_string_literal: true

require_relative "../../pipeline/runtime/adapter"
require_relative "docker_hub"

module Aethor
  module Adapters
    module Runtime
      # Podman runtime adapter; engine + compose availability live in nested dependents.
      class Podman < Pipeline::Runtime::Adapter
        class << self
          # @return [Symbol]
          def runtime_id
            :podman
          end

          # @return [Array<String>] the Compose command line of the runtime
          def compose_cli
            %w[podman-compose]
          end

          # @return [String]
          def cli_name
            "podman"
          end

          # @return [Array<Class>]
          def dependents
            [Engine, Compose]
          end

          # @return [Array<String>] the Compose specification's names and those podman-compose also reads
          def compose_files
            [
              *Pipeline::Runtime::HostHooks::COMPOSE_FILES,
              "podman-compose.yaml",
              "podman-compose.yml",
              "docker-compose.yml",
              "docker-compose.yaml",
            ]
          end

          # @return [Pipeline::Runtime::ImageRegistry] Podman's short names resolve to Docker Hub by default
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

require_relative "podman/engine"
require_relative "podman/compose"
