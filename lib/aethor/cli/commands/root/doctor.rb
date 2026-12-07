# frozen_string_literal: true

require_relative "../root"
require_relative "../../command"
require_relative "../../../interactors/commands/root/doctor"

module Aethor
  module Cli
    module Commands
      class Root
        # Validate platform configuration, graph integrity, and runtime health (`aethor doctor`).
        # +--fix+ first repairs what aethor can repair on this workstation.
        class Doctor < Command
          desc "doctor", I18n.t("cli.commands.root.doctor.desc")
          long_desc long_help("cli.commands.root.doctor")
          method_option :fix, type: :boolean, default: false, desc: I18n.t("cli.commands.root.doctor.options.fix")
          method_option :yes, type: :boolean, default: false, desc: I18n.t("cli.commands.root.doctor.options.yes")
          def doctor
            run_interactor(Interactors::Commands::Root::Doctor, fix: options[:fix])
          end

          default_task :doctor
        end
      end
    end
  end
end
