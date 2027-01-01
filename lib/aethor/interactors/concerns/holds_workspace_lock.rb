# frozen_string_literal: true

require_relative "../../pipeline/product_root"
require_relative "../../pipeline/runtime/workspace_lock"

module Aethor
  module Interactors
    module Concerns
      # The part of a step that writes the workspace runs holding its {Pipeline::Runtime::WorkspaceLock}, so two
      # processes of aethor do not write one workspace at once, whoever calls the step (the CLI or an extension). A
      # step asks what it asks before it takes the lock. A directory that is no workspace takes none: the step says
      # what is wrong. When another verb holds the lock the step fails with the message that names it, which the CLI
      # prints once and ends with exit 1.
      module HoldsWorkspaceLock
        private

        # @yield the part that writes
        # @return [Object] the block's result
        # @raise [Interactor::Failure] when another verb holds the lock
        def holding_workspace(&)
          root = Pipeline::ProductRoot.current
          return yield unless Pipeline::ProductRoot.pack?(root)

          Pipeline::Runtime::WorkspaceLock.hold(root, &)
        rescue Pipeline::Runtime::WorkspaceLock::Held => held
          context.fail!(error: held.message)
        end
      end
    end
  end
end
