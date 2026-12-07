# frozen_string_literal: true

require_relative "../adapters/runtime/docker/docker_engine"
require_relative "runtime_trust_guidance"
require_relative "tls_ca_guidance"
require_relative "../presenters/guidance/runtime_trust"

module Aethor
  module Host
    # Host changes +aethor init+ may need, and the answer given for them.
    #
    # +start_engine+ (start the container engine), +trust_mise+ (trust the
    # workspace runtime manager configs) and +install_ca+ (install the local HTTPS CA).
    class HostConsent
      ITEM_SCOPE = "cli.commands.workspace.init.consent.items"

      # Without a TTY each change keeps the default it had before the grouped prompt.
      NON_INTERACTIVE = {
        start_engine: -> { Adapters::Runtime::Docker::DockerEngine.non_interactive_start? },
        trust_mise: -> { true },
        install_ca: -> { false },
      }.freeze

      # The answer for each pending change.
      Decision = Data.define(:answers) do
        # @return [Hash{Symbol => Boolean}] +:install_ca+ and +:start_engine+ for the stack start
        def bringup
          {
            install_ca: answers.fetch(:install_ca, false),
            start_engine: answers.fetch(:start_engine, false),
          }
        end

        # @return [Symbol, nil] +:trust+ or +:declined+ when the runtime manager configs needed
        #   trust, +nil+ when they did not
        def mise_trust
          return unless answers.key?(:trust_mise)

          answers.fetch(:trust_mise) ? :trust : :declined
        end
      end

      class << self
        # @return [Array<Symbol>] the changes this host needs, in prompt order
        def pending
          {
            start_engine: Adapters::Runtime::Docker::DockerEngine.consent_needed?,
            trust_mise: RuntimeTrustGuidance.consent_needed?,
            install_ca: TlsCaGuidance.consent_needed?,
          }.select { |_item, needed| needed }.keys
        end

        # @param pending [Array<Symbol>]
        # @param answer [Boolean] one answer for every change
        # @return [Decision]
        def decide(pending, answer)
          Decision.new(answers: pending.to_h { |item| [item, answer] })
        end

        # @param pending [Array<Symbol>]
        # @return [Decision]
        def non_interactive(pending)
          Decision.new(answers: pending.to_h { |item| [item, NON_INTERACTIVE.fetch(item).call] })
        end

        # @param item [Symbol]
        # @return [String] the line that describes +item+ in the prompt
        def item_text(item)
          return Presenters::Guidance::RuntimeTrust.consent_item if item == :trust_mise

          I18n.t("#{ITEM_SCOPE}.#{item}")
        end
      end
    end
  end
end
