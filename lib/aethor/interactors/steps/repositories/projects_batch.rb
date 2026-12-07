# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../workspace/apps/project_initializer"

module Aethor
  module Interactors
    module Steps
      module Repositories
        # Runs project initialization across local repositories and reports statuses.
        #
        # Subclasses declare +SCOPE+, plus Template Method hooks
        # ({#entries}, {#invoke}, {#start_message}).
        class ProjectsBatch < Base
          SUCCESS_STATUSES = %i[initialized skipped].freeze
          SHARED_SCOPE = "interactors.steps.repositories.projects_batch"

          def call
            return announce_empty if entries.empty?

            announce_start(entries.size)
            entries.each { |repo| handle(repo) }
          end

          private

          def handle(repo)
            name = repo.name
            spin(I18n.t("#{SHARED_SCOPE}.spinning", name: name)) do |spinner|
              outcome = invoke(repo)
              return fail_unavailable(spinner, outcome) if outcome.status == :unavailable

              finish(spinner, outcome, name)
            end
          end

          def finish(spinner, outcome, name)
            status = outcome.status
            spinner.conclude(
              self.class::SUCCESS_STATUSES.include?(status),
              outcome.format_message(message_for(status, name)),
            )
          end

          def message_for(status, name)
            scope = self.class::SCOPE
            I18n.t(
              "#{scope}.statuses.#{status}",
              default: [:"#{scope}.statuses.skipped"],
              name: name,
            )
          end

          def fail_unavailable(spinner, outcome)
            step = outcome.step
            suffix = step ? I18n.t("#{SHARED_SCOPE}.unavailable_suffix", step: step) : ""
            spinner.error(I18n.t("#{SHARED_SCOPE}.unavailable", suffix: suffix))
            fail_reported(I18n.t("#{SHARED_SCOPE}.fail_error"))
          end

          def announce_empty
            say_status(:ok, empty_message, :green)
          end

          def announce_start(count)
            say_status(:setup, start_message(count), :cyan)
          end

          def empty_message
            translate(:empty)
          end

          def entries
            raise(NotImplementedError, "Subclasses must implement the #{__method__} method")
          end

          def invoke(_repo)
            raise(NotImplementedError, "Subclasses must implement the #{__method__} method")
          end

          def start_message(_count)
            raise(NotImplementedError, "Subclasses must implement the #{__method__} method")
          end
        end
      end
    end
  end
end
