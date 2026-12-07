# frozen_string_literal: true

require_relative "../../base"

module Aethor
  module Interactors
    module Steps
      module Workstation
        # Makes sure a package manager is chosen before host tools are installed
        # ({Cli::Consent#package_manager_ready?}); halts when the user cancels.
        class PackageManager < Base
          def call
            halt unless consent.package_manager_ready?
          end
        end
      end
    end
  end
end
