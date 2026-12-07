# frozen_string_literal: true

require_relative "../../base"
require_relative "../apps/skills"
require_relative "../../../workspace/apps/project_initializer"
require_relative "../../../workspace/skills/skills_source"

module Aethor
  module Interactors
    module Steps
      module Repositories
        # Links the agent skills of every cloned workspace app (+aethor init+, +aethor sync+).
        #
        # The skills copy is fetched once, for the first app. A failure only warns:
        # skills help agents, they do not block the workspace. Does nothing while skills are off
        # ({Aethor::Workspace::Skills::SkillsSource#enabled?}).
        class LinkSkills < Base
          SCOPE = "interactors.steps.repositories.link_skills"

          def call
            return unless Aethor::Workspace::Skills::SkillsSource.new.enabled?

            Aethor::Workspace::Apps::ProjectInitializer.present_entries.each_with_index do |repo, index|
              result = link(repo, fetched: index.positive?)
              warn_failed(repo, result) if result.failure?
              break unless Aethor::Workspace::Skills::SkillsSource.new.present?
            end
          end

          private

          # @param repo [Aethor::Config::Entries::Repository]
          # @param fetched [Boolean] whether this run already fetched the skills copy
          # @return [Interactor::Context]
          def link(repo, fetched:)
            Steps::Apps::Skills.call(
              shell:,
              options:,
              fetched:,
              app_root: repo.absolute_path,
            )
          end

          # Names the app; repeats the reason only when {Steps::Apps::Skills} did not print it.
          #
          # @param repo [Aethor::Config::Entries::Repository]
          # @param result [Interactor::Context]
          # @return [void]
          def warn_failed(repo, result)
            name = repo.name
            message = result.reported ? translate(:not_linked, name:) : translate(:failed, name:, error: result.error)
            say_status(:warn, message, :yellow)
          end
        end
      end
    end
  end
end
