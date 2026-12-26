# frozen_string_literal: true

require "thor"
require "tty-prompt"
require_relative "concerns/interaction"
require_relative "concerns/resolves_consent_band"
require_relative "concerns/resolves_runtime_socket"
require_relative "concerns/resolves_engine_start"
require_relative "concerns/resolves_install_ca"
require_relative "concerns/resolves_package_manager"
require_relative "concerns/resolves_repairs"
require_relative "concerns/resolves_services"

module Aethor
  module Cli
    # The questions a verb asks in the middle of its steps.
    #
    # Some answers depend on what an earlier step did: the CA can be trusted only
    # once the TLS tool is installed, and runtime manager configs only once the repositories are
    # cloned. So the CLI cannot ask before it calls the verb's interactor. It
    # injects this object instead ({Concerns::Execution}), and the step asks when
    # it gets there. The prompts and the +--yes+ policy stay in the CLI.
    class Consent
      INIT_SCOPE = "cli.commands.workspace.init"

      include Concerns::Interaction
      include Concerns::ResolvesConsentBand
      include Concerns::ResolvesRuntimeSocket
      include Concerns::ResolvesEngineStart
      include Concerns::ResolvesInstallCa
      include Concerns::ResolvesPackageManager
      include Concerns::ResolvesRepairs
      include Concerns::ResolvesServices

      # @param shell [Thor::Shell::Basic]
      # @param prompt [TTY::Prompt]
      # @param options [Hash] the command's options (+--yes+, +--force+)
      def initialize(shell:, prompt:, options:)
        @shell = shell
        @prompt = prompt
        @options = options
      end

      # @return [Boolean] whether a person answers the prompts
      def interactive?
        prompt.input.tty?
      end

      # @return [Boolean] +false+ when the user cancelled the choice of package manager
      def package_manager_ready?
        ensure_package_manager_configured!
      end

      # @return [Boolean]
      def start_engine?
        resolve_start_engine
      end

      # @return [Boolean]
      def install_ca?
        resolve_install_ca
      end

      # One answer for the host changes of +aethor init+; trusts the runtime manager configs when accepted.
      #
      # @return [Hash{Symbol => Boolean}] +:install_ca+ and +:start_engine+
      def host_changes
        resolve_grouped_consent
      end

      # @return [Boolean] +false+ when the stack start must wait for access to the runtime's socket
      def socket_ready?
        resolve_runtime_socket!
      end

      # @param repos [Array<#repo_alias, #missing_labels>] repositories the workspace cannot dockerize yet
      # @return [Boolean] +false+ after the user declined one (the cancel is announced)
      def continue_without?(repos)
        accepted = repos.all? do |repo|
          prompt_yes?(
            I18n.t(
              "#{INIT_SCOPE}.prompts.continue_without",
              alias: repo.repo_alias,
              missing: repo.missing_labels,
            )
          )
        end
        accepted || announce_init_cancelled
      end

      # The default profile when the pack has one, the only profile when there is one, else the one the
      # user picks.
      #
      # @param choices [#names, #automatic] {Interactors::Steps::Profile::Select::ChoiceSet}
      # @return [String] the profile name, empty after the user cancelled (the cancel is announced)
      # @raise [Thor::Error] when a choice is needed and no terminal can answer
      def profile(choices)
        choices.automatic || chosen_profile(choices.names)
      rescue TTY::Reader::InputInterrupt
        announce_init_cancelled
        ""
      end

      private

      attr_reader :shell, :options

      def chosen_profile(names)
        require_interactive_terminal
        prompt.select(I18n.t("#{INIT_SCOPE}.prompts.select"), names, cycle: true)
      end

      def require_interactive_terminal
        return if interactive?

        raise Thor::Error, I18n.t("#{INIT_SCOPE}.errors.interactive_required")
      end

      def announce_init_cancelled
        announce_cancelled(I18n.t("#{INIT_SCOPE}.cancel"))
        false
      end
    end
  end
end
