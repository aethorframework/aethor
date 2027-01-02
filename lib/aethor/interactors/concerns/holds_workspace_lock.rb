# frozen_string_literal: true

require_relative "../../pipeline/product_root"
require_relative "../../pipeline/runtime/workspace_claims"
require_relative "../../pipeline/runtime/workspace_lock"

module Aethor
  module Interactors
    module Concerns
      # The part of a step that writes the workspace runs holding the locks it needs
      # ({Pipeline::Runtime::WorkspaceLock}, {Pipeline::Runtime::WorkspaceClaims}), so two processes of aethor do not
      # write one thing at once, whoever calls the step (the CLI or an extension). A step asks what it asks before it
      # takes them. A directory that is no workspace takes none: the step says what is wrong. When another verb holds
      # one the step fails with the message that names it, which the CLI prints once and ends with exit 1.
      module HoldsWorkspaceLock
        private

        # @param claims [Array<Pipeline::Runtime::WorkspaceLock::Claim>] what the block needs; the whole workspace by
        #   default
        # @yield the part that writes
        # @return [Object] the block's result
        # @raise [Interactor::Failure] when another verb holds one of them
        def holding_workspace(claims = workspace_claims.everything, &)
          root = Pipeline::ProductRoot.current
          return yield unless Pipeline::ProductRoot.pack?(root)

          Pipeline::Runtime::WorkspaceLock.hold(root, claims, &)
        rescue Pipeline::Runtime::WorkspaceLock::Held => held
          context.fail!(error: held.message)
        end

        # The render is written by a verb that starts or restarts, and only while it renders.
        #
        # @yield
        # @return [Object]
        def holding_render(&) = holding_workspace(workspace_claims.render, &)

        # @return [Pipeline::Runtime::WorkspaceClaims] what each kind of verb needs
        def workspace_claims = @_workspace_claims ||= Pipeline::Runtime::WorkspaceClaims.new
      end
    end
  end
end
