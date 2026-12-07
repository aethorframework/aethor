# frozen_string_literal: true

require_relative "../../base"
require_relative "../../steps/stack/soft_purge"
require_relative "../../steps/workspace/remove_artifacts"
require_relative "../../steps/self_update/uninstall_hint"

module Aethor
  module Interactors
    module Commands
      module Root
        # Teardown of the per-user files of aethor (`aethor implode`).
        #
        # Soft-purges the platform compose stack (volumes + always-on BuildKit prune),
        # then removes the per-user state and data directories, and finally prints the
        # command that removes the program (never runs it). Does not uninstall host tools,
        # delete workspace packs or clones, purge app-local compose, or prune scoped Buildx history.
        class Implode < ::Aethor::Interactors::Base
          include Interactor::Flow

          SCOPE = "interactors.commands.root.implode"

          flow Interactors::Steps::Stack::SoftPurge, Interactors::Steps::Workspace::RemoveArtifacts

          def call
            assign_soft_purge_flags
            announce_plan
            run_flow_steps
            announce_done
          end

          private

          def assign_soft_purge_flags
            context.remove_volumes = true
            context.include_local_compose = false
            context.prune_build_cache = true
            context.prune_build_history = false
          end

          def announce_plan
            say_status(:system, translate(:starting), :cyan)
            say_status(:system, translate(:stack_purge), :cyan)
            say_status(:system, translate(:build_cache), :cyan)
            say_status(:system, translate(:artifacts), :cyan)
          end

          def announce_done
            say_status(:ok, translate(:finished), :green)
            command = Interactors::Steps::SelfUpdate::UninstallHint.new.command
            say_status(:next, command ? translate(:uninstall_command, command:) : translate(:uninstall_other), :cyan)
          end
        end
      end
    end
  end
end
