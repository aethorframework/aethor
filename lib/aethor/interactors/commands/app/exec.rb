# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/compose_exec"
require_relative "../../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Commands
      module App
        # Runs a non-interactive compose exec against one service on the on-disk
        # platform artifact. Never renders a missing compose file. Child
        # stdout/stderr are already streamed by {Pipeline::Runtime::PlatformStack.exec}.
        class Exec < ::Aethor::Interactors::Base
          include Interactors::Concerns::ComposeExec

          SCOPE = "interactors.commands.app.exec"

          private

          def invoke_compose
            Pipeline::Runtime::PlatformStack.exec(service: service, command: command)
          end
        end
      end
    end
  end
end
