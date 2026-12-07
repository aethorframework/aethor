# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../workspace/skills/skills_link"
require_relative "../../../workspace/skills/skills_source"

module Aethor
  module Interactors
    module Steps
      module Apps
        # Links one workspace app `.agents/skills` to the local copy of the skills repository
        # ({Aethor::Workspace::Skills::SkillsSource}), cloning or updating it first. Run by
        # {Steps::Repositories::LinkSkills} (+aethor init+, +aethor sync+) and +aethor add+. Does nothing,
        # and says nothing, while skills are off ({Aethor::Workspace::Skills::SkillsSource#enabled?}).
        #
        # Context: +app_root+ (the app checkout) and optional +fetched+.
        class Skills < ::Aethor::Interactors::Base
          SCOPE = "interactors.steps.apps.skills"
          RELATIVE_PATH = Aethor::Workspace::Skills::SkillsLink::RELATIVE_PATH
          # Status label, color and message key for each {Aethor::Workspace::Skills::SkillsLink} status.
          OUTCOMES = {
            skipped: [:skip, :yellow, :skipped],
            changed: [:ok, :green, :changed],
            unsafe: [:error, :red, :unsafe],
            missing_source: [:error, :red, :failed],
          }.freeze
          # Failure message key for the statuses that stop the step.
          ERRORS = { unsafe: :unsafe_error, missing_source: :failed_error }.freeze

          def call
            return unless skills_source.enabled?
            return fail_missing_source unless source_available?

            status = Aethor::Workspace::Skills::SkillsLink.new(app_root: context.app_root, target: source_path).call
            announce(status)
            fail_with(status) if ERRORS.key?(status)
          end

          private

          def skills_source
            @skills_source ||= Aethor::Workspace::Skills::SkillsSource.new
          end

          def source_path
            skills_source.path
          end

          # +context.fetched+ (set by {Steps::Repositories::LinkSkills} after the first app) reuses
          # the copy fetched in this run instead of updating it again.
          def source_available?
            context.fetched ? skills_source.present? : fetch_source.available?
          end

          def fetch_source
            announce_fetch(skills_source.present? ? :updating : :cloning)
            skills_source.ensure_present.tap { |result| announce_stale if result.status == :stale }
          end

          def announce_fetch(key)
            say_status(:skills, translate(key, url: skills_source.url), :cyan)
          end

          def announce_stale
            say_status(:warn, translate(:offline_fallback, path: source_path), :yellow)
          end

          def announce(status)
            label, color, key = OUTCOMES.fetch(status)
            say_status(
              label,
              translate(
                key,
                path: RELATIVE_PATH,
                app: File.basename(context.app_root.to_s),
                reason: status,
              ),
              color,
            )
          end

          def fail_with(status)
            fail_reported(translate(ERRORS.fetch(status), path: RELATIVE_PATH))
          end

          def fail_missing_source
            say_status(:error, translate(:missing_source), :red)
            say_status(:warn, translate(:missing_source_resolution, url: skills_source.url), :yellow)
            fail_reported(translate(:missing_source_error))
          end
        end
      end
    end
  end
end
