# frozen_string_literal: true

require_relative "../../command"
require_relative "../../../interactors/commands/workspace/remove"

module Aethor
  module Cli
    module Commands
      class Workspace
        # Takes a service out of the workspace (`aethor remove NAME`).
        #
        # The steps are {Interactors::Commands::Workspace::Remove}; the question before deleting a clone
        # is asked through {Cli::Consent}.
        class Remove < Command
          SCOPE = "cli.commands.workspace.remove"

          desc "remove NAME", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          method_option :delete,
            type: :boolean,
            default: false,
            desc: I18n.t("#{SCOPE}.options.delete")
          method_option :yes, type: :boolean, default: false, desc: I18n.t("#{SCOPE}.options.yes")
          def remove(name)
            run_interactor(Interactors::Commands::Workspace::Remove, name:)
          end

          default_task :remove
        end
      end
    end
  end
end
