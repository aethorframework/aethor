# frozen_string_literal: true

require_relative "../../pipeline/runtime/adapter"

module Aethor
  module Adapters
    module Runtime
      # Docker runtime adapter; engine + compose availability live in nested dependents.
      class Docker < Pipeline::Runtime::Adapter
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
