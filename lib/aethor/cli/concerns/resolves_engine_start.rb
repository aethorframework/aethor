# frozen_string_literal: true

require_relative "../../pipeline/runtime/platform_stack"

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
          engine = Aethor::Pipeline::Runtime::PlatformStack.engine
          return engine.unattended_start? unless prompt.input.tty?

          question = engine.start_question
          question ? prompt_yes?(question) : false
        end
      end
    end
  end
end
