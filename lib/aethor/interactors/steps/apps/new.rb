# frozen_string_literal: true

require_relative "../../base"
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
        # → RefreshImage → skills → remediations.
        class New < ::Aethor::Interactors::Base
          include Interactor::Organizer

          organize Interactors::Steps::Apps::AethorifyNew,
            Interactors::Steps::Workspace::AppendRepository,
            Interactors::Steps::Apps::RefreshImage,
            Skills,
            Interactors::Steps::Apps::NewFinish
        end
      end
    end
  end
end
