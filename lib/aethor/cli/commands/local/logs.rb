# frozen_string_literal: true

require_relative "../../command"
require_relative "../../../interactors/commands/local/logs"
require_relative "../../concerns/resolves_apps_application"

module Aethor
  module Cli
    module Commands
      class Local
        # Stream local application logs (`aethor logs`).
        class Logs < Command
          desc "logs [APP]", I18n.t("cli.commands.local.logs.desc")
          method_option :follow,
            type: :boolean,
            default: true,
            aliases: "-f",
            desc: I18n.t("cli.commands.local.options.follow")
          long_desc long_help("cli.commands.local.logs")
          def logs(app = nil)
            run_interactor(
              Interactors::Commands::Local::Logs,
              service: named_application(app),
              follow: options[:follow],
            )
          end

          default_task :logs

          no_commands do
            include Concerns::ResolvesAppsApplication
          end
        end
      end
    end
  end
end
