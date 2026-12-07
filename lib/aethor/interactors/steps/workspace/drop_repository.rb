# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/pack/workspace/schema"
require_relative "../../../workspace/apps/contract/standardize/workspace_remove"

module Aethor
  module Interactors
    module Steps
      module Workspace
        # Takes +context.service+ out of the +services:+ map of pack +.aethor/workspace.yml+, leaving the
        # rest of the file as it is. Counterpart of {AppendRepository}.
        class DropRepository < Base
          SCOPE = "interactors.steps.workspace.drop_repository"

          def call
            status = remover.write.status
            return say_status(:ok, translate(:dropped, name:), :green) if status == :changed

            say_status(:error, translate(status, name:), :red)
            fail_reported(translate(:failed, name:))
          end

          private

          def remover
            Aethor::Workspace::Apps::Contract::Standardize::WorkspaceRemove
              .new(path: Pipeline::Pack::Workspace::Schema.config_path, app_alias: name)
          end

          def name
            context.service
          end
        end
      end
    end
  end
end
