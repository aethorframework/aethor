# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../workspace/repositories/repository_installer"

module Aethor
  module Interactors
    module Steps
      module Repositories
        # Removes local clone directories declared in workspace.yml.
        class RemoveRepos < Base
          SCOPE = "interactors.steps.repositories.remove_repos"

          def call
            return announce_none if present_entries.empty?

            announce_removing(present_entries.size)
            present_entries.each { |entry| handle_entry(entry) }
          end

          private

          def handle_entry(entry)
            slug = entry.slug
            spin(translate(:spinning, slug: slug)) do |spinner|
              spinner.map_outcome(
                Aethor::Workspace::Repositories::RepositoryInstaller.remove(entry),
                remove_outcomes(slug),
                fallback: [:warn, translate(:skipped, slug: slug)],
              )
            end
          end

          def remove_outcomes(slug)
            {
              removed: [:success, translate(:removed, slug: slug)],
              missing: [:warn, translate(:missing, slug: slug)],
              failed: [:warn, translate(:failed, slug: slug)],
            }
          end

          def present_entries
            @_present_entries ||= Aethor::Workspace::Repositories::RepositoryInstaller.present_entries
          end

          def announce_none
            say_status(:ok, translate(:empty), :green)
          end

          def announce_removing(count)
            say_status(:setup, translate(:start, count: count), :cyan)
          end
        end
      end
    end
  end
end
