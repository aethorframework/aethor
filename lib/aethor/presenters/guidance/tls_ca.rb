# frozen_string_literal: true

require_relative "../../support/host_os"
require_relative "../guidance"

module Aethor
  module Presenters
    module Guidance
      # OS-keyed consent and remediation copy for trusting the local CA of the TLS tool.
      #
      # Predicates stay on {Host::TlsCaGuidance}; this presenter only builds strings.
      class TlsCa
        include Guidance

        SCOPE = "presenters.guidance.tls_ca"

        class << self
          # @return [String]
          def prompt_message
            translate(:"prompt.#{resolution_os_key}")
          end

          # @return [String]
          def untrusted_message
            translate(:"untrusted.#{resolution_os_key}")
          end

          # @return [Symbol] :macos or :linux for locale lookup
          def resolution_os_key
            Support::HostOs.os_key == :macos ? :macos : :linux
          end
        end
      end
    end
  end
end
