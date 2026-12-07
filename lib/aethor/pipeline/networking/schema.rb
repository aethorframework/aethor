# frozen_string_literal: true

require "pathname"

require_relative "../../adapters/registry"
require_relative "../rendering/schema"

module Aethor
  module Pipeline
    module Networking
      # Constants for networking and TLS orchestration.
      module Schema
        # URL schemes.
        module Tls
          SCHEME_HTTP = "http"
          SCHEME_HTTPS = "https"
        end

        # Certificate file names under {.cert_dir}.
        module CertificateFiles
          CERT_NAMES_FILENAME = "certificate_names"
        end

        # The ingress module and the ports the ingress routes to, from the capability adapters.
        module Modules
          INGRESS_MODULE = Aethor::Adapters::Registry.default_adapter(:ingress).module_name

          DEFAULT_PORTS =
            Aethor::Adapters::Registry
              .services
              .select(&:routed?)
              .to_h { |service| [service.module_name, service.port] }
              .freeze
        end

        include Tls
        include CertificateFiles
        include Modules

        class << self
          # @return [Pathname]
          def cert_dir
            Pathname(Rendering::Schema.output_dir).join("certs")
          end

          # @return [Pathname]
          def cert_file
            cert_dir.join("tls.pem")
          end

          # @return [Pathname]
          def key_file
            cert_dir.join("tls-key.pem")
          end

          # @return [Pathname]
          def dynamic_tls_dir
            cert_dir.join("dynamic")
          end

          # @return [Pathname]
          def dynamic_tls_file
            dynamic_tls_dir.join("tls.yml")
          end
        end
      end
    end
  end
end
