# frozen_string_literal: true

require_relative "../../base"
require_relative "clone_repos"
require_relative "initialize_projects"

module Aethor
  module Interactors
    module Steps
      module Repositories
        # Provisions the local workspace by cloning repos and initializing projects.
        class Setup < ::Aethor::Interactors::Base
          include Interactor::Organizer

          organize Interactors::Steps::Repositories::CloneRepos, Interactors::Steps::Repositories::InitializeProjects
        end
      end
    end
  end
end
