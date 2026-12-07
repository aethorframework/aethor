# frozen_string_literal: true

require_relative "phase"
require_relative "../workspace/lock"
require_relative "../workstation/install_tools"
require_relative "../workstation/package_manager"

module Aethor
  module Interactors
    module Steps
      module Init
        # This machine: the package manager, the host tools of the profile and +aethor.lock+, which records
        # their versions.
        class Machine < Phase
          SCOPE = "interactors.steps.init.machine"

          flow Steps::Workstation::PackageManager, Steps::Workstation::InstallTools, Steps::Workspace::Lock

          private

          def summary
            count = context.tools_installed.to_i
            count.positive? ? translate(:installed, count:) : translate(:ready)
          end
        end
      end
    end
  end
end
