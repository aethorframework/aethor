# frozen_string_literal: true

require_relative "../root"
require_relative "../../command"
require_relative "../../../interactors/commands/root/implode"

module Aethor
  module Cli
    module Commands
      class Root
        # Removes the per-user files of aethor (`aethor implode`).
        class Implode < Command
          SCOPE = "cli.commands.root.implode"

          desc "implode", I18n.t("#{SCOPE}.desc")
          method_option :force,
            type: :boolean,
            aliases: "-f",
            default: false,
            hide: true,
            desc: I18n.t("#{SCOPE}.options.force")
          long_desc long_help(SCOPE)
          def implode
            run_interactor(Interactors::Commands::Root::Implode)
          end

          default_task :implode
        end
      end
    end
  end
end
