# frozen_string_literal: true

require_relative "phase"
require_relative "../repositories/initialize_projects"
require_relative "../repositories/link_skills"
require_relative "../workstation/bootstrap/gate"
require_relative "../workstation/bootstrap/persist"
require_relative "../../../workspace/apps/project_initializer"
require_relative "../../../workspace/skills/skills_source"

module Aethor
  module Interactors
    module Steps
      module Init
        # The projects of the services and, while skills are on, their agent skills, on the first run
        # ({Workstation::Bootstrap::Gate}); the workspace is marked bootstrapped once its containers started.
        class Projects < Phase
          SCOPE = "interactors.steps.init.projects"

          flow Steps::Workstation::Bootstrap::Gate,
            Steps::Repositories::InitializeProjects,
            Steps::Repositories::LinkSkills,
            Steps::Workstation::Bootstrap::Persist
          optional Steps::Repositories::InitializeProjects, Steps::Repositories::LinkSkills

          private

          def summary
            translate(outcome)
          end

          def outcome
            return :already_initialized unless context.initialize_projects
            return :nothing_to_initialize if Aethor::Workspace::Apps::ProjectInitializer.present_entries.empty?

            with_skills(context.stack_ready ? :initialized : :waiting_for_containers)
          end

          # The summary names the skills only while they are on.
          def with_skills(key)
            skills_source.enabled? ? :"#{key}_with_skills" : key
          end

          def skills_source
            @skills_source ||= Aethor::Workspace::Skills::SkillsSource.new
          end
        end
      end
    end
  end
end
