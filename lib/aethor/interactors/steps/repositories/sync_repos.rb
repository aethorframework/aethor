# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../workspace/repositories/repository_installer"

module Aethor
  module Interactors
    module Steps
      module Repositories
        # Fetches and pulls repositories that are already present locally.
        class SyncRepos < Base
          SCOPE = "interactors.steps.repositories.sync_repos"

          def call
            return announce_none if present_entries.empty?

            announce_syncing(present_entries.size)
            present_entries.each { |entry| handle_entry(entry) }
          end

          private

          def handle_entry(entry)
            slug = entry.slug
            spin(translate(:spinning, slug: slug)) do |spinner|
              status = Aethor::Workspace::Repositories::RepositoryInstaller.sync(entry)
              return fail_unavailable(spinner) if status == :unavailable

              spinner.map_outcome(
                status,
                sync_outcomes(slug),
                fallback: [:warn, translate(:skipped, slug: slug)],
              )
            end
          end

          def sync_outcomes(slug)
            {
              synced: [:success, translate(:synced, slug: slug)],
              not_syncable: [:warn, translate(:not_syncable, slug: slug)],
              missing: [:warn, translate(:missing, slug: slug)],
            }
          end

          def fail_unavailable(spinner)
            name = Aethor::Workspace::Repositories::RepositoryInstaller.vcs_name
            spinner.error(translate(:required, name: name))
            fail_reported(translate(:unavailable, name: name))
          end

          def present_entries
            @_present_entries ||= Aethor::Workspace::Repositories::RepositoryInstaller.present_entries
          end

          def announce_none
            say_status(:ok, translate(:empty), :green)
          end

          def announce_syncing(count)
            say_status(:setup, translate(:start, count: count), :cyan)
          end
        end
      end
    end
  end
end
