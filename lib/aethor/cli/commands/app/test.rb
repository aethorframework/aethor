# frozen_string_literal: true

require_relative "../../command"
require_relative "../../concerns/resolves_apps_application"
require_relative "../../../interactors/commands/app/test"

module Aethor
  module Cli
    module Commands
      class App
        # Runs the in-container test suite (RSpec) of a workspace application (`aethor test [APP] [ARGS...]`).
        class Test < Command
          SCOPE = "cli.commands.app.test"

          stop_on_unknown_option! :test

          desc "test [APP] [ARGS...]", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          def test(*args)
            service, rspec_args = application_and_args(args)
            run_interactor(
              Interactors::Commands::App::Test,
              service:,
              checkout_path: checkout_path_for(service),
              rspec_args:,
            )
          end

          default_task :test

          no_commands do
            include Concerns::ResolvesAppsApplication
          end
        end
      end
    end
  end
end
