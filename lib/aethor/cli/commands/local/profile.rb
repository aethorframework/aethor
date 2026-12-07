# frozen_string_literal: true

require_relative "../../command"
require_relative "../../../interactors/commands/local/profile"

module Aethor
  module Cli
    module Commands
      class Local
        # Lists the local pack profiles, or switches the active one.
        class Profile < Command
          SCOPE = "cli.commands.local.profile"

          desc "profile [NAME]", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          def profile(name = nil)
            run_interactor(Interactors::Commands::Local::Profile, profile: name.to_s.strip)
          end

          default_task :profile
        end
      end
    end
  end
end
