# frozen_string_literal: true

require_relative "../../command"
require_relative "../../../interactors/commands/local/up"
require_relative "../../concerns/reconcile_mode"
require_relative "../../concerns/resolves_install_ca"
require_relative "../../concerns/resolves_engine_start"
require_relative "../../concerns/resolves_apps_application"

module Aethor
  module Cli
    module Commands
      class Local
        # Start applications in the local runtime (`aethor up`).
        #
        # Starting the whole stack also applies the reconcile plan (`aethor plan`),
        # so pending app migrations and image roll-outs run too.
        class Up < Command
          desc "up [APP]", I18n.t("cli.commands.local.up.desc")
          long_desc long_help("cli.commands.local.up")
          def up(app = nil)
            run_interactor(
              Interactors::Commands::Local::Up,
              service: optional_application(app),
              install_ca: resolve_install_ca,
              start_engine: resolve_start_engine,
              **local_reconcile_context,
            )
          end

          default_task :up

          no_commands do
            include Concerns::ReconcileMode
            include Concerns::ResolvesInstallCa
            include Concerns::ResolvesEngineStart
            include Concerns::ResolvesAppsApplication
          end
        end
      end
    end
  end
end
