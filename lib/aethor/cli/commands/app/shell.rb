# frozen_string_literal: true

require_relative "../../command"
require_relative "../../concerns/resolves_apps_application"
require_relative "../../../interactors/commands/app/shell"

module Aethor
  module Cli
    module Commands
      class App
        # Open an interactive shell in the application (`aethor shell [APP] [COMMAND...]`).
        class Shell < Command
          SCOPE = "cli.commands.app.shell"
          DEFAULT_COMMAND = %w[bash].freeze

          map "shell" => :open_shell

          desc "shell [APP] [COMMAND...]", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          def open_shell(*args)
            ensure_interactive_tty
            service, command = application_and_args(args)

            run_interactor(
              Interactors::Commands::App::Shell,
              service:,
              command: command.empty? ? DEFAULT_COMMAND : command,
            )
          end

          default_task :open_shell

          no_commands do
            include Concerns::ResolvesAppsApplication
          end

          private

          # @return [void]
          # @raise [Thor::Error]
          def ensure_interactive_tty
            return if $stdin.tty? && $stdout.tty?

            raise Thor::Error, I18n.t("#{SCOPE}.errors.non_tty")
          end
        end
      end
    end
  end
end
