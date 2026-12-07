# frozen_string_literal: true

require_relative "../../host/tls_ca_guidance"
require_relative "../../presenters/guidance/tls_ca"

module Aethor
  module Cli
    module Concerns
      # Resolves +install_ca+ for stack-start commands via {Host::TlsCaGuidance}
      # and {Presenters::Guidance::TlsCa}.
      #
      # Included inside command +no_commands+ so it is not registered as a Thor verb.
      module ResolvesInstallCa
        private

        # @return [Boolean]
        def resolve_install_ca
          return false unless Aethor::Host::TlsCaGuidance.consent_needed?
          return false unless prompt.input.tty?

          prompt_yes?(Aethor::Presenters::Guidance::TlsCa.prompt_message)
        end
      end
    end
  end
end
