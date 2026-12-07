# frozen_string_literal: true

require_relative "../../command"
require_relative "../../../interactors/commands/local/restart"
require_relative "../../concerns/resolves_apps_application"

module Aethor
  module Cli
    module Commands
      class Local
        # Restart applications in the local runtime (`aethor restart`).
        class Restart < Command
          desc "restart [APP]", I18n.t("cli.commands.local.restart.desc")
          long_desc long_help("cli.commands.local.restart")
          def restart(app = nil)
            run_interactor(Interactors::Commands::Local::Restart, service: optional_application(app))
          end

          default_task :restart

          no_commands do
            include Concerns::ResolvesAppsApplication
          end
        end
      end
    end
  end
end
