# frozen_string_literal: true

require_relative "../root"
require_relative "../../command"
require_relative "../../../interactors/commands/root/self_update"

module Aethor
  module Cli
    module Commands
      class Root
        # Update this aethor installation (`aethor self-update [--check]`).
        class SelfUpdate < Command
          SCOPE = "cli.commands.root.self_update"

          desc "self-update", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          method_option :check, type: :boolean, default: false, desc: I18n.t("#{SCOPE}.options.check")
          def self_update
            run_interactor(Interactors::Commands::Root::SelfUpdate, check: options[:check])
          end

          default_task :self_update
        end
      end
    end
  end
end
