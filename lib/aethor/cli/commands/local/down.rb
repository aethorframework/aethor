# frozen_string_literal: true

require_relative "../../command"
require_relative "../../../interactors/commands/local/down"
require_relative "../../concerns/resolves_apps_application"

module Aethor
  module Cli
    module Commands
      class Local
        # Stop applications in the local runtime (`aethor down`).
        class Down < Command
          desc "down [APP]", I18n.t("cli.commands.local.down.desc")
          method_option :remove,
            type: :boolean,
            default: false,
            desc: I18n.t("cli.commands.local.down.options.remove")
          long_desc long_help("cli.commands.local.down")
          def down(app = nil)
            run_interactor(Interactors::Commands::Local::Down, service: optional_application(app))
          end

          default_task :down

          no_commands do
            include Concerns::ResolvesAppsApplication
          end
        end
      end
    end
  end
end
