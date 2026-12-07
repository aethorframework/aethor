# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../workspace/bootstrapped_marker"
require_relative "../../../workspace/repositories/repository_installer"

module Aethor
  module Interactors
    module Steps
      module Repositories
        # Clones repositories declared in workspace.yml but missing locally.
        class CloneRepos < Base
          SCOPE = "interactors.steps.repositories.clone_repos"

          def call
            return announce_all_cloned if missing_entries.empty?

            announce_cloning(missing_entries.size)
            missing_entries.each { |entry| handle_entry(entry) }
          end

          private

          def handle_entry(entry)
            slug = entry.slug
            spin(translate(:spinning, slug: slug)) do |spinner|
              report_clone(spinner, entry, slug)
            end
          end

          def report_clone(spinner, entry, slug)
            status = Aethor::Workspace::Repositories::RepositoryInstaller.install(entry)
            return fail_unavailable(spinner) if status == :unavailable

            invalidate_bootstrap if status == :cloned
            spinner.map_outcome(
              status,
              clone_outcomes(slug, entry.directory_name),
              fallback: [:warn, translate(:skipped, slug: slug)],
            )
          end

          def invalidate_bootstrap
            Aethor::Workspace::BootstrappedMarker.clear!
            context.bootstrap_dirty = true
          end

          def clone_outcomes(slug, basename)
            {
              cloned: [:success, translate(:cloned, slug: slug, basename: basename)],
              not_installable: [:warn, translate(:not_installable, slug: slug)],
              exists: [:warn, translate(:exists, slug: slug)],
            }
          end

          def fail_unavailable(spinner)
            name = Aethor::Workspace::Repositories::RepositoryInstaller.vcs_name
            spinner.error(translate(:required, name: name))
            fail_reported(translate(:unavailable, name: name))
          end

          def missing_entries
            @_missing_entries ||= Aethor::Workspace::Repositories::RepositoryInstaller.missing_entries
          end

          def announce_all_cloned
            say_status(:ok, translate(:empty), :green)
          end

          def announce_cloning(count)
            say_status(:setup, translate(:start, count: count), :cyan)
          end
        end
      end
    end
  end
end
