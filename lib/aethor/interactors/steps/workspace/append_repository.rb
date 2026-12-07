# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/pack/workspace/schema"
require_relative "../../../workspace/apps/contract/standardize/workspace_append"

module Aethor
  module Interactors
    module Steps
      module Workspace
        # Appends the new alias to pack `.aethor/workspace.yml` after aethorify new
        # so Compose can discover the service on RefreshImage.
        class AppendRepository < Base
          SCOPE = "interactors.steps.workspace.append_repository"

          def call
            status = append.write.status
            return fail_status(status) unless status == :changed

            say_status(:ok, translate(:changed, alias: context.app_alias), :green)
          end

          private

          def append
            Aethor::Workspace::Apps::Contract::Standardize::WorkspaceAppend.new(
              path: workspace_yml_path,
              app_alias: context.app_alias,
              remote: context.remote,
            )
          end

          def workspace_yml_path
            context.workspace_yml_path || Pipeline::Pack::Workspace::Schema.config_path
          end

          def fail_status(status)
            say_status(:error, translate(status, alias: context.app_alias), :red)
            say_status(:warn, translate(:"#{status}_resolution"), :yellow)
            fail_reported(translate(:"#{status}_error"))
          end
        end
      end
    end
  end
end
