# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "../../command"
require_relative "../../target_lookup"
require_relative "../../concerns/reconcile_mode"
require_relative "../../concerns/resolves_apps_application"
require_relative "../../../interactors/commands/local/status"
require_relative "../../../interactors/steps/targets/detail"
require_relative "../../../pipeline/bound_adapters"

module Aethor
  module Cli
    module Commands
      class Local
        # Display local runtime status (`aethor status`).
        #
        # With +-v+ and no +-a+, also prints the reconcile target and observed
        # resources, and the discovery catalog when discovery is enabled.
        class Status < Command
          desc "status [APP]", I18n.t("cli.commands.local.status.desc")
          long_desc long_help(
            "cli.commands.local.status",
            discovery: ::Aethor::Pipeline::BoundAdapters.for(:discovery).display_name,
          )
          def status(app = nil)
            target = TargetLookup.find(app)
            return run_interactor(Interactors::Steps::Targets::Detail, target:) if target

            run_interactor(
              Interactors::Commands::Local::Status,
              service: named_application(app),
              **local_reconcile_context,
            )
          end

          default_task :status

          no_commands do
            include Concerns::ReconcileMode
            include Concerns::ResolvesAppsApplication
          end
        end
      end
    end
  end
end
