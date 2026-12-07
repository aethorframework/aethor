# frozen_string_literal: true

require_relative "../../command"
require_relative "../../../interactors/commands/workspace/sync"

module Aethor
  module Cli
    module Commands
      class Workspace
        # Pulls the services and initializes their projects again (`aethor sync`); with +--fresh+ deletes
        # the clones and clones them again. The question of +--fresh+ is asked through {Cli::Consent}.
        class Sync < Command
          SCOPE = "cli.commands.workspace.sync"

          desc "sync", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          method_option :fresh, type: :boolean, default: false, desc: I18n.t("#{SCOPE}.options.fresh")
          method_option :yes, type: :boolean, default: false, desc: I18n.t("#{SCOPE}.options.yes")
          def sync
            run_interactor(Interactors::Commands::Workspace::Sync)
          end

          default_task :sync
        end
      end
    end
  end
end
