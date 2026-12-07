# frozen_string_literal: true

require_relative "projects_batch"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../../presenters/guidance/stack"

module Aethor
  module Interactors
    module Steps
      module Repositories
        # Initializes cloned repositories for local development (runtime, deps, hooks, containers).
        class InitializeProjects < ProjectsBatch
          SCOPE = "interactors.steps.repositories.initialize_projects"

          def call
            super
            announce_runtime_next_steps unless Pipeline::Runtime::PlatformStack.running?
          end

          private

          def entries
            @_entries ||= Aethor::Workspace::Apps::ProjectInitializer.present_entries
          end

          def invoke(repo)
            Aethor::Workspace::Apps::ProjectInitializer
              .install(repo, skip_platform_containers: !!context.stack_ready) { |step| announce_step(repo.name, step) }
          end

          def announce_step(name, step)
            return unless verbose?

            say_status(:setup, translate(:step, name: name, step: step), :cyan)
          end

          def announce_runtime_next_steps
            say_status(:warn, Presenters::Guidance::Stack.deferred_message, :yellow)
            say_status(
              :next,
              Presenters::Guidance::Stack.next_steps(available: Pipeline::Runtime::PlatformStack.available?),
              :cyan,
            )
          end

          def start_message(count)
            translate(:start, count: count)
          end
        end
      end
    end
  end
end
