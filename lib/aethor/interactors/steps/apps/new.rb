# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/holds_workspace_lock"
require_relative "aethorify_new"
require_relative "../workspace/append_repository"
require_relative "refresh_image"
require_relative "skills"
require_relative "new_finish"

module Aethor
  module Interactors
    module Steps
      module Apps
        # Creates a new Rails microservice: aethorify new → workspace append
        # → RefreshImage → skills → remediations. The workspace lock is held from the workspace append on, after
        # +aethorify new+ has asked what it asks.
        class New < ::Aethor::Interactors::Base
          include Interactors::Concerns::HoldsWorkspaceLock

          RECORD = [
            Interactors::Steps::Workspace::AppendRepository,
            Interactors::Steps::Apps::RefreshImage,
            Skills,
            Interactors::Steps::Apps::NewFinish,
          ].freeze
          SCAFFOLD = Interactors::Steps::Apps::AethorifyNew

          def call
            SCAFFOLD.call!(context)
            holding_workspace(workspace_claims.change(context.app_alias)) do
              RECORD.each { |step| step.call!(context) }
            end
          end
        end
      end
    end
  end
end
