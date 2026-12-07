# frozen_string_literal: true

require_relative "../../command"
require_relative "../../../interactors/commands/workspace/init"

module Aethor
  module Cli
    module Commands
      class Workspace
        # Brings the workspace to its declared state (`aethor init`).
        #
        # The remotes given as arguments become the services of a new workspace, or are added to the one
        # that exists. The steps are {Interactors::Commands::Workspace::Init}. The prompts they
        # need on the way (profile, package manager, host changes, incomplete
        # repositories) are asked through {Cli::Consent}.
        class Init < Command
          SCOPE = "cli.commands.workspace.init"

          desc "init [REMOTE...]", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          method_option :profile, type: :string, banner: "NAME", desc: I18n.t("#{SCOPE}.options.profile")
          method_option :yes, type: :boolean, default: false, desc: I18n.t("#{SCOPE}.options.yes")
          method_option :rebind,
            type: :boolean,
            default: false,
            desc: I18n.t("#{SCOPE}.options.rebind")
          method_option :eject,
            type: :boolean,
            default: false,
            desc: I18n.t("#{SCOPE}.options.eject")
          def init(*remotes)
            run_interactor(Interactors::Commands::Workspace::Init, remotes:)
          end

          default_task :init
        end
      end
    end
  end
end
