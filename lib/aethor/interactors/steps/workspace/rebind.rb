# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/previous_stack_retire"
require_relative "../../../workspace/binding/installation_binding"
require_relative "../../../workspace/binding/installation_errors"

module Aethor
  module Interactors
    module Steps
      module Workspace
        # Relocates the Community installation binding to an explicit ProductRoot, and stops the stacks of the
        # workspace bound before ({Concerns::PreviousStackRetire}).
        class Rebind < ::Aethor::Interactors::Base
          include Interactors::Concerns::PreviousStackRetire

          SCOPE = "interactors.steps.workspace.rebind"

          # @return [void]
          def call
            relocated(
              *Aethor::Workspace::Binding::InstallationBinding.rebind!(target_root).values_at(:previous, :current)
            )
          rescue Aethor::Workspace::Binding::InstallationError => error
            context.fail!(error: error.message)
          end

          private

          # Says where the binding moved, then stops the stacks of the workspace bound before, if another one was.
          def relocated(previous, current)
            say translate(:relocated, previous: previous || translate(:unbound), current:)
            retire_previous_stacks(previous) unless [nil, current].include?(previous)
          end

          def target_root
            explicit = context.target.to_s.strip
            return explicit unless explicit.empty?

            options.fetch("workspace", nil) || options.fetch(:workspace, nil).to_s
          end
        end
      end
    end
  end
end
