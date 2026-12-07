# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../../workspace/repositories/repository_installer"
require_relative "../../../workspace/apps/compose_resolver"

module Aethor
  module Interactors
    module Steps
      module Stack
        # Best-effort compose purge before destructive pipelines (sync --fresh, implode).
        #
        # Callers set context flags (defaults when unset):
        # - +remove_volumes+ — false
        # - +include_local_compose+ — true (sync --fresh); implode sets false
        # - +prune_build_cache+ — false; implode sets true (informational)
        # - +prune_build_history+ — false; sync --fresh sets true (soft)
        #
        # Missing runtime/pack or purge failures warn and succeed.
        class SoftPurge < Base
          SCOPE = "interactors.steps.stack.soft_purge"

          # Locates repository compose files that a purge may also target.
          module LocalCompose
            module_function

            # @return [Array<String>]
            def paths
              Aethor::Workspace::Apps::ComposeResolver.purgeable_local_files(
                Aethor::Workspace::Repositories::RepositoryInstaller.present_entries.map(&:absolute_path),
                platform_compose: Aethor::Workspace::Repositories::RepositoryInstaller.compose_file,
              )
            end
          end
          private_constant :LocalCompose

          def call
            return announce_skip unless Pipeline::Runtime::PlatformStack.available?

            purge_targets.each { |artifact_path| purge_one(artifact_path) }
            prune_build_cache if prune_build_cache?
            prune_build_history if prune_build_history?
          end

          private

          def purge_targets
            return [nil] unless include_local_compose?

            [nil, *LocalCompose.paths]
          end

          def purge_one(artifact_path)
            spin(spinner_label(artifact_path)) do |spinner|
              spinner.map_outcome(
                Pipeline::Runtime::PlatformStack.purge(remove_volumes: remove_volumes?, artifact_path:),
                outcomes,
                fallback: [:warn, translate(:unexpected)],
              )
            end
          end

          def prune_build_cache
            spin(translate(:spinner_build_cache)) do |spinner|
              spinner.map_outcome(
                Pipeline::Runtime::PlatformStack.prune_build_cache,
                build_cache_outcomes,
                fallback: [:warn, translate(:unexpected)],
              )
            end
          end

          def prune_build_history
            spin(translate(:spinner_build_history)) do |spinner|
              spinner.map_outcome(
                Pipeline::Runtime::PlatformStack.prune_build_history,
                build_history_outcomes,
                fallback: [:warn, translate(:unexpected)],
              )
            end
          end

          def outcomes
            {
              purged: [:success, translate(:purged)],
              skipped: [:success, translate(:skipped_artifact)],
              failed: [:warn, translate(:failed)],
              unavailable: [:warn, translate(:unavailable)],
            }
          end

          def build_cache_outcomes
            {
              pruned: [:success, translate(:build_cache_pruned)],
              failed: [:warn, translate(:build_cache_failed)],
              unavailable: [:warn, translate(:unavailable)],
            }
          end

          def build_history_outcomes
            {
              pruned: [:success, translate(:build_history_pruned)],
              skipped: [:success, translate(:build_history_skipped)],
              failed: [:warn, translate(:build_history_failed)],
              unavailable: [:warn, translate(:unavailable)],
            }
          end

          def spinner_label(artifact_path)
            return translate(:spinner) unless artifact_path

            translate(:spinner_local, path: File.basename(File.dirname(artifact_path)))
          end

          def remove_volumes?
            !!context.remove_volumes
          end

          # Default true when unset so sync --fresh keeps local-compose purge without seeding.
          def include_local_compose?
            context.include_local_compose != false
          end

          def prune_build_cache?
            !!context.prune_build_cache
          end

          def prune_build_history?
            !!context.prune_build_history
          end

          def announce_skip
            say_status(:warn, translate(:skip), :yellow)
          end
        end
      end
    end
  end
end
