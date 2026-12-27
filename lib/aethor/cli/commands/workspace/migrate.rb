# frozen_string_literal: true

require_relative "../../command"
require_relative "../../../interactors/commands/workspace/migrate"

module Aethor
  module Cli
    module Commands
      class Workspace
        # Moves the configuration of an earlier release to the files that replace it (`aethor migrate`).
        class Migrate < Command
          SCOPE = "cli.commands.workspace.migrate"

          desc "migrate", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          method_option :dry_run, type: :boolean, default: false, desc: I18n.t("#{SCOPE}.options.dry_run")
          def migrate
            run_interactor(Interactors::Commands::Workspace::Migrate)
          end

          default_task :migrate
        end
      end
    end
  end
end
