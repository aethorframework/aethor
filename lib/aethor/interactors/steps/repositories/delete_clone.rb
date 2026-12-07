# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../workspace/repositories/repository_installer"

module Aethor
  module Interactors
    module Steps
      module Repositories
        # With +--delete+, deletes the checkout of +context.service+ ({Workspace::PlanRemoval} asked
        # first). Without it the clone stays and the line says where.
        class DeleteClone < Base
          SCOPE = "interactors.steps.repositories.delete_clone"

          OUTCOMES = {
            removed: [:ok, :green],
            missing: [:ok, :green],
            failed: [:warn, :yellow],
          }.freeze

          def call
            return unless clone.present?
            return say_status(:ok, translate(:kept, name:, path:), :green) unless options[:delete]

            status = Aethor::Workspace::Repositories::RepositoryInstaller.remove(clone)
            kind, color = OUTCOMES.fetch(status)
            say_status(kind, translate(status, name:, path:), color)
          end

          private

          def clone
            context.clone
          end

          def name
            context.service
          end

          def path
            clone.directory_name
          end
        end
      end
    end
  end
end
