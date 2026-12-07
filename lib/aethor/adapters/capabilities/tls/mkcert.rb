# frozen_string_literal: true

require_relative "../../../support/command_check"
require_relative "../../../support/process_runner"
require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module Tls
        # mkcert: a local certificate authority that signs the certificate of the platform domain.
        #
        # It runs on the host, so its catalog module only marks the capability active; nothing of it
        # runs in the stack.
        class Mkcert < Service
          COMMAND = "mkcert"

          class << self
            # @return [String]
            def module_name = COMMAND

            # @return [String]
            def display_name = "mkcert"

            # @return [Symbol] the +implementation+ of the TLS secret it serves
            def tls_id = :mkcert

            # @return [String]
            def command = COMMAND

            # @return [Boolean]
            def available?
              Support::CommandCheck.new(command).passes?
            end

            # @return [Boolean] whether its CA is in the trust store of the OS
            def ca_trusted?
              CaTrust.trusted?
            end

            # Installs its CA in the trust store of the OS; the OS may ask for a password.
            #
            # @param preamble [String] printed before the OS asks
            # @return [Boolean]
            def install_ca(preamble:)
              Support::ProcessRunner.call_interactive(command, "-install", preamble:)
            end

            # @param cert_file [Pathname]
            # @param key_file [Pathname]
            # @param names [Array<String>] the names the certificate covers
            # @return [Boolean]
            def write_certificate(cert_file:, key_file:, names:)
              Support::ProcessRunner.call(command, "-cert-file", cert_file.to_s, "-key-file", key_file.to_s, *names)
            end
          end
        end
      end
    end
  end
end

require_relative "mkcert/ca_trust"
