# frozen_string_literal: true

require_relative "../../command"
require_relative "../../target_lookup"
require_relative "../../../interactors/commands/local/rebuild"
require_relative "../../../interactors/steps/targets/rebuild"
require_relative "../../concerns/resolves_apps_application"

module Aethor
  module Cli
    module Commands
      class Local
        # Force a full Docker image rebuild for one app service (`aethor rebuild`).
        class Rebuild < Command
          desc "rebuild [APP]", I18n.t("cli.commands.local.rebuild.desc")
          long_desc long_help("cli.commands.local.rebuild")
          def rebuild(app = nil)
            target = TargetLookup.find(app)
            return run_interactor(Interactors::Steps::Targets::Rebuild, target:) if target

            run_interactor(Interactors::Commands::Local::Rebuild, service: required_application(app))
          end

          default_task :rebuild

          no_commands do
            include Concerns::ResolvesAppsApplication
          end
        end
      end
    end
  end
end
