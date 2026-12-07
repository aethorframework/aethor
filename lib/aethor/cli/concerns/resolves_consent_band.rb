# frozen_string_literal: true

require_relative "../../host/host_consent"
require_relative "../../host/runtime_trust_guidance"
require_relative "../../presenters/guidance/runtime_trust"

module Aethor
  module Cli
    module Concerns
      # One consent for the host changes of +aethor init+: start the container
      # engine, trust the workspace runtime manager configs, install the local HTTPS CA.
      #
      # Only the changes this host needs are listed ({Host::HostConsent}).
      # +--yes+ accepts them. Without a TTY each keeps its previous default: the
      # engine starts where the OS allows it, runtime manager configs are trusted, and the CA
      # is not installed. Declining keeps all three off; init goes on and prints
      # the remediations.
      # Included inside command +no_commands+.
      module ResolvesConsentBand
        CONSENT_SCOPE = "cli.commands.workspace.init.consent"

        private

        # @return [Hash{Symbol => Boolean}] +:install_ca+ and +:start_engine+ for the stack start
        def resolve_grouped_consent
          decision = consent_for(Aethor::Host::HostConsent.pending)
          apply_mise_trust(decision)
          decision.bringup
        end

        # @param pending [Array<Symbol>]
        # @return [Aethor::Host::HostConsent::Decision]
        def consent_for(pending)
          consent = Aethor::Host::HostConsent
          return consent.decide(pending, true) if force_flag?
          return consent.non_interactive(pending) unless prompt.input.tty?

          consent.decide(pending, pending.any? && grouped_answer(pending))
        end

        # @param pending [Array<Symbol>]
        # @return [Boolean]
        def grouped_answer(pending)
          shell.say_status(:consent, I18n.t("#{CONSENT_SCOPE}.header"), :cyan)
          pending.each { |item| shell.say("  - #{Aethor::Host::HostConsent.item_text(item)}") }
          prompt.yes?(I18n.t("#{CONSENT_SCOPE}.prompt"))
        end

        # @param decision [Aethor::Host::HostConsent::Decision]
        # @return [void]
        def apply_mise_trust(decision)
          case decision.mise_trust
          when :trust then Aethor::Host::RuntimeTrustGuidance.trust_paths
          when :declined then announce_mise_trust_declined
          end
        end

        def announce_mise_trust_declined
          guidance = Aethor::Presenters::Guidance::RuntimeTrust
          shell.say_status(:warn, guidance.declined_message, :yellow)
          Aethor::Host::RuntimeTrustGuidance.untrusted_paths.each do |path|
            shell.say_status(:next, guidance.remediation_message(path), :cyan)
          end
        end
      end
    end
  end
end
