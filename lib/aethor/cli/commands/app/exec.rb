# frozen_string_literal: true

require_relative "../../command"
require_relative "../../concerns/resolves_apps_application"
require_relative "../../../interactors/commands/app/exec"

module Aethor
  module Cli
    module Commands
      class App
        # Execute a non-interactive command in the application (`aethor exec [APP] COMMAND...`).
        class Exec < Command
          SCOPE = "cli.commands.app.exec"

          desc "exec [APP] COMMAND...", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          def exec(*args)
            service, command = application_and_args(args) unless args.empty?
            raise Thor::Error, I18n.t("#{SCOPE}.errors.empty_command") if command.to_a.empty?

            run_interactor(Interactors::Commands::App::Exec, service:, command:)
          end

          default_task :exec

          no_commands do
            include Concerns::ResolvesAppsApplication
          end
        end
      end
    end
  end
end
