# frozen_string_literal: true

require_relative "../../adapters/runtime/docker/docker_engine"

module Aethor
  module Cli
    module Concerns
      # Resolves +start_engine+ for install / stack-start commands.
      #
      # Included inside command +no_commands+ so it is not registered as a Thor verb.
      module ResolvesEngineStart
        private

        # @return [Boolean]
        def resolve_start_engine
          return false unless Aethor::Adapters::Runtime::Docker::DockerEngine.consent_needed?
          return Aethor::Adapters::Runtime::Docker::DockerEngine.non_interactive_start? unless prompt.input.tty?

          prompt_yes?(Aethor::Adapters::Runtime::Docker::DockerEngine.prompt_message)
        end
      end
    end
  end
end
