# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/compose_exec"
require_relative "../../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Commands
      module App
        # Opens an interactive compose exec (TTY allocated) against one service on
        # the on-disk platform artifact. Never renders a missing compose file.
        # Child stdio are already attached by {Pipeline::Runtime::PlatformStack.shell}.
        class Shell < ::Aethor::Interactors::Base
          include Interactors::Concerns::ComposeExec

          SCOPE = "interactors.commands.app.shell"

          private

          def invoke_compose
            Pipeline::Runtime::PlatformStack.shell(service: service, command: command)
          end
        end
      end
    end
  end
end
