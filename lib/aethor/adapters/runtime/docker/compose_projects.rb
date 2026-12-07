# frozen_string_literal: true

require_relative "../../../support/process_runner"

module Aethor
  module Adapters
    module Runtime
      class Docker
        # The Compose projects whose containers a Compose file started, from the labels Docker Compose puts
        # on each container: the project, and the files it was started from.
        module ComposeProjects
          CLI = "docker"
          PROJECT_LABEL = "com.docker.compose.project"
          CONFIG_FILES_LABEL = "com.docker.compose.project.config_files"

          module_function

          # @param config_file [String] absolute path of the Compose file
          # @return [Array<String>] the projects, each once; none when the engine does not answer
          def of(config_file)
            result = Support::ProcessRunner.capture(
              CLI, "ps", "--all",
              "--filter", "label=#{CONFIG_FILES_LABEL}=#{config_file}",
              "--format", %({{.Label "#{PROJECT_LABEL}"}})
            )
            result.success ? result.stdout.lines.map(&:strip).reject(&:empty?).uniq : []
          end
        end
      end
    end
  end
end
