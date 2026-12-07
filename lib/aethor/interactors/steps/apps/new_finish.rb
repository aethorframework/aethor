# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "../../base"

module Aethor
  module Interactors
    module Steps
      module Apps
        # Operator remediations after a successful `aethor add NAME` pipeline.
        class NewFinish < Base
          SCOPE = "interactors.steps.apps.new_finish"

          def call
            hooks = Aethor::Adapters::Registry.default_adapter(:hook_managers)
            warn(:hooks_install, command: hooks.install_command, config: hooks.config_files.first)
            warn(:github_repo, remote: context.remote)
            warn(:aethor_up)
          end

          private

          def warn(key, **opts)
            say_status(:warn, translate(key, **opts), :yellow)
          end
        end
      end
    end
  end
end
