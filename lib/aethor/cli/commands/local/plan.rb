# frozen_string_literal: true

require_relative "../../command"
require_relative "../../concerns/reconcile_options"
require_relative "../../concerns/reconcile_mode"
require_relative "../../../interactors/commands/local/plan"

module Aethor
  module Cli
    module Commands
      class Local
        # Reconcile plan for the local configuration (`aethor plan`).
        class Plan < Command
          SCOPE = "cli.commands.local.plan"

          desc "plan", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          Concerns::ReconcileOptions.declare!(self, SCOPE)
          def plan
            run_local_reconcile(Interactors::Commands::Local::Plan)
          end

          default_task :plan

          no_commands do
            include Concerns::ReconcileMode
          end
        end
      end
    end
  end
end
