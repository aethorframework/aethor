# frozen_string_literal: true

module Aethor
  module Pipeline
    module Runtime
      # Raised when runtime execution fails.
      class RuntimeError < StandardError
        # @param messages [Array<String>]
        def initialize(messages)
          @messages = Array(messages)
          super(@messages.join("; "))
        end

        # @return [Array<String>]
        attr_reader :messages
      end

      # Raised when +metadata.name+ of workspace.yml changed after the stack was rendered in the same run.
      # It is not a {RuntimeError}, so it is never mistaken for an unavailable runtime: the command stops.
      class WorkspaceRenamedError < StandardError; end
    end
  end
end
