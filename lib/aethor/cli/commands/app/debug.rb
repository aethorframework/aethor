# frozen_string_literal: true

require_relative "../../command"
require_relative "../../concerns/resolves_apps_application"
require_relative "../../../interactors/commands/app/debug"
require_relative "../../../workspace/apps/detector"

module Aethor
  module Cli
    module Commands
      class App
        # Open a framework-aware debugging session (`aethor debug [APP] [COMMAND...]`).
        class Debug < Command
          SCOPE = "cli.commands.app.debug"
          RAILS_COMMAND = %w[bin/rails console].freeze

          desc "debug [APP] [COMMAND...]", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          def debug(*args)
            ensure_interactive_tty

            service, command = application_and_args(args)
            run_interactor(
              Interactors::Commands::App::Debug,
              service:,
              command: resolved_command(service, command),
            )
          end

          default_task :debug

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

          # @param service [String]
          # @param argv [Array<String>]
          # @return [Array<String>]
          # @raise [Thor::Error]
          def resolved_command(service, argv)
            path = checkout_path_for(service)
            return argv unless argv.empty?

            framework_command(path)
          end

          # @param path [String]
          # @return [Array<String>]
          # @raise [Thor::Error]
          def framework_command(path)
            if Aethor::Workspace::Apps::Detector.detect(path) == Aethor::Workspace::Apps::Detector::RAILS
              return RAILS_COMMAND
            end

            raise Thor::Error, I18n.t("#{SCOPE}.errors.unsupported")
          end
        end
      end
    end
  end
end
