# frozen_string_literal: true

require_relative "../../base"
require_relative "../../steps/init/close"
require_relative "../../steps/init/containers"
require_relative "../../steps/init/machine"
require_relative "../../steps/init/projects"
require_relative "../../steps/init/services"
require_relative "../../steps/init/workspace"
require_relative "../../../config/host_file"
require_relative "../../../config/install_state"
require_relative "../../../presenters/init"
require_relative "../../../support/locale/active"
require_relative "../../../support/verbosity"

module Aethor
  module Interactors
    module Commands
      module Workspace
        # Brings the workspace to its declared state (`aethor init`).
        #
        # It runs in phases ({Steps::Init}), each reported as one line ({Presenters::Init}): the workspace
        # (pack seeded when missing, profile), this machine (package manager, tools, lock), the services
        # (clones, audit), the containers (consent for the host changes, render and start) and the projects
        # (first run only). Then the apps portal and the next steps. Every run converges, so it is safe to
        # repeat after editing the pack.
        class Init < Base
          include Interactor::Organizer

          PHASES = [
            Steps::Init::Workspace,
            Steps::Init::Machine,
            Steps::Init::Services,
            Steps::Init::Containers,
            Steps::Init::Projects,
          ].freeze

          before do
            # The host's file, when the host has none yet, with what the state files of earlier releases held.
            Config::HostFile.default.ensure!(
              Config::InstallState::KEY => Config::InstallState.legacy_package_manager,
              Support::Locale::Active::KEY => Support::Locale::Active.legacy_name,
            )
            Support::Locale::Active.ensure_for_init!
            context.start_engine = false
            presenter = verbose? || Support::Verbosity.enabled? ? Presenters::Init::Verbose : Presenters::Init
            context.init_report ||= presenter.new(context.shell, labels: PHASES.map(&:label))
          end

          organize(*PHASES, Steps::Init::Close)
        end
      end
    end
  end
end
