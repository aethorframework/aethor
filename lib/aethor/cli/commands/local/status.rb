# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "../../command"
require_relative "../../target_lookup"
require_relative "../../concerns/reconcile_mode"
require_relative "../../concerns/resolves_apps_application"
require_relative "../../live/captured_shell"
require_relative "../../live/view"
require_relative "../../../interactors/commands/local/status"
require_relative "../../../interactors/steps/targets/detail"
require_relative "../../../pipeline/bound_adapters"

module Aethor
  module Cli
    module Commands
      class Local
        # Display local runtime status (`aethor status`).
        #
        # In a terminal and without APP it is live ({Live::View}): the frame is read again every two seconds and drawn
        # in place until Ctrl+C. Outside a terminal, with APP or with +--static+ it prints once and keeps its exit code.
        # With +-v+ and no +-a+, also prints the reconcile target and observed
        # resources, and the discovery catalog when discovery is enabled.
        class Status < Command
          desc "status [APP]", I18n.t("cli.commands.local.status.desc")
          method_option :static,
            type: :boolean,
            default: false,
            desc: I18n.t("cli.commands.local.status.options.static")
          long_desc long_help(
            "cli.commands.local.status",
            discovery: ::Aethor::Pipeline::BoundAdapters.for(:discovery).display_name,
          )
          def status(app = nil)
            target = TargetLookup.find(app)
            return run_interactor(Interactors::Steps::Targets::Detail, target:) if target
            return live if live?(app)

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

            # @param app [String, nil]
            # @return [Boolean] whether the frame follows the workspace: in a terminal, without APP or +--static+
            def live?(app)
              !app && !options[:static] && $stdout.tty?
            end

            # Draws the frame of the workspace until Ctrl+C; exits 0.
            def live
              with_product_root_override do
                Aethor::Support::Verbosity.with(verbose?) { Live::View.new(method(:frame)).run }
              end
            end

            # @return [String] one frame of the workspace, as +aethor status --static+ prints it; a failure is in it
            def frame
              captured = Live::CapturedShell.new(colors: shell.set_color("x", :red) != "x")
              Interactors::Commands::Local::Status.call(
                **interactor_context(shell: captured, service: nil, **local_reconcile_context),
              )
              captured.text
            end
          end
        end
      end
    end
  end
end
