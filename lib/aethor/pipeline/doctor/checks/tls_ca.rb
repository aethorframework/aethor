# frozen_string_literal: true

require_relative "../../../host/tls_ca_guidance"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Warns when the local CA of the TLS tool is not yet in the OS trust store.
        class TlsCa
          SCOPE = "pipeline.doctor.checks.tls_ca"

          class << self
            # @return [Symbol]
            def id
              :tls_ca
            end

            # @return [Symbol]
            def section = :machine

            # @return [Finding]
            def call
              return ok_finding unless ::Aethor::Host::TlsCaGuidance.consent_needed?

              Base.warning(id, I18n.t("#{SCOPE}.untrusted"), repairs: [:trust_ca])
            end

            private

            def ok_finding
              Base.ok(id, I18n.t("#{SCOPE}.ok"), note: I18n.t("#{SCOPE}.note"))
            end
          end
        end
      end
    end
  end
end
