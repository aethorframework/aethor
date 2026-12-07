# frozen_string_literal: true

require_relative "../../config/install_state"
require_relative "../../support/host_os"
require_relative "../../support/verbosity"

module Aethor
  module Cli
    module Concerns
      # Ensures +/.aethor/package_manager+ is chosen (OS suggestion + optional confirm).
      #
      # Single OS candidate → persist it. Multiple → Y/n for the suggestion,
      # then +prompt.select+ when declined. The detected OS and the suggestion
      # taken are said only with +-v+. Included inside command +no_commands+.
      module ResolvesPackageManager
        SCOPE = "cli.concerns.resolves_package_manager"

        private

        # @return [Boolean] +false+ when the operator cancels selection
        def ensure_package_manager_configured!
          return true if Config::InstallState.package_manager_configured?

          persist_resolved_package_manager
        rescue TTY::Reader::InputInterrupt
          announce_package_manager_cancelled
        end

        def persist_resolved_package_manager
          name = resolve_package_manager_name.to_s
          return announce_package_manager_cancelled if name.empty?

          Config::InstallState.write_package_manager!(name)
          true
        end

        def resolve_package_manager_name
          announce_host_os
          return sole_or_suggested_package_manager unless prompt.input.tty?

          choose_package_manager
        end

        def choose_package_manager
          return announce_using_suggested(suggested_package_manager) if single_package_manager?
          return suggested_package_manager if accept_suggested_package_manager?

          prompt.select(I18n.t("#{SCOPE}.prompts.select"), package_manager_choices, cycle: true)
        end

        def sole_or_suggested_package_manager
          announce_using_suggested(suggested_package_manager)
        end

        def announce_host_os
          return unless Support::Verbosity.enabled?

          shell.say(I18n.t("#{SCOPE}.detected", os_key: Support::HostOs.os_key))
        end

        def announce_using_suggested(name)
          shell.say(I18n.t("#{SCOPE}.using_suggested", name: name)) if Support::Verbosity.enabled?
          name
        end

        def accept_suggested_package_manager?
          prompt_yes?(I18n.t("#{SCOPE}.prompts.use_suggested", name: suggested_package_manager))
        end

        def single_package_manager?
          package_manager_choices.one?
        end

        def package_manager_choices
          @_package_manager_choices ||= Support::HostOs.package_managers
        end

        def suggested_package_manager
          @_suggested_package_manager ||=
            Support::HostOs.suggested_package_manager ||
            package_manager_choices.first ||
            Config::InstallState::DEFAULT_PACKAGE_MANAGER
        end

        def announce_package_manager_cancelled
          announce_cancelled(I18n.t("#{SCOPE}.cancel"))
          false
        end
      end
    end
  end
end
