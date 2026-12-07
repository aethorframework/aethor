# frozen_string_literal: true

require_relative "../../host/tls_ca_guidance"
require_relative "../../presenters/guidance/tls_ca"

module Aethor
  module Interactors
    module Concerns
      # Forwards +context.install_ca+ into stack start and warns when the local CA
      # remains untrusted after the operator skipped (or could not give) consent.
      module TlsCaInstall
        private

        # @return [Boolean]
        def install_ca?
          context.install_ca == true
        end

        # @return [void]
        def warn_untrusted_ca_if_needed
          return if install_ca?
          return unless Host::TlsCaGuidance.consent_needed?

          say_status(:warn, Presenters::Guidance::TlsCa.untrusted_message, :yellow)
        end
      end
    end
  end
end
