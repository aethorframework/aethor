# frozen_string_literal: true

require "pathname"
require "rbconfig"

require_relative "../../../../support/command_check"
require_relative "../../../../support/process_runner"
require_relative "../mkcert"

module Aethor
  module Adapters
    module Capabilities
      module Tls
        class Mkcert
          # Best-effort detection of whether the local mkcert CA is in the OS trust store.
          #
          # Unknown platforms and failed probes are treated as untrusted (false negatives
          # preferred over skipping a needed install).
          module CaTrust
            LINUX_CA_GLOBS = %w[/usr/local/share/ca-certificates/mkcert*.crt /etc/ssl/certs/*mkcert*].freeze

            module_function

            # @return [Boolean]
            def trusted?
              pem = root_ca_file
              return false unless pem

              darwin_trusted?(pem) || linux_trusted?
            end

            # @return [Pathname, nil]
            def root_ca_file
              path = caroot_directory&.join("rootCA.pem")
              path if path&.file?
            end

            # @return [Pathname, nil]
            def caroot_directory
              return unless Support::CommandCheck.new("mkcert").passes?

              result = Support::ProcessRunner.capture("mkcert", "-CAROOT")
              return unless result.success

              Pathname(result.stdout.to_s.strip)
            end

            # @param pem [Pathname]
            # @return [Boolean]
            def darwin_trusted?(pem)
              return false unless host_os.match?(/darwin/i)

              Support::ProcessRunner.capture("security", "verify-cert", "-c", pem.to_s).success
            end

            # @return [Boolean]
            def linux_trusted?
              return false unless host_os.match?(/linux/i)

              LINUX_CA_GLOBS.any? { |pattern| !Dir.glob(pattern).empty? }
            end

            # @return [String]
            def host_os
              RbConfig::CONFIG.fetch("host_os", "")
            end
          end
        end
      end
    end
  end
end
