# frozen_string_literal: true

require "yaml"

require_relative "../../adapters/hooks"
require_relative "../../adapters/registry"
require_relative "../../support/host_os"
require_relative "errors"
require_relative "ingress_adapters"
require_relative "schema"
require_relative "tls_mode"
require_relative "tls_policy"

module Aethor
  module Pipeline
    module Networking
      # Provisions local TLS material with the TLS adapter of the policy.
      #
      # Certificate files are written whenever provisioning runs. Installing the
      # local CA into the OS trust store is gated by +install_ca+ and skipped when
      # the adapter already reports the CA as trusted.
      class TlsProvisioner
        class << self
          # @param policy [TlsPolicy]
          # @param tls [TlsMode]
          # @return [Boolean]
          def provision(policy, tls: TlsMode::PROVISION)
            new(policy, tls:).provision
          end

          # @param implementation [Symbol, nil] the +implementation+ of a TLS secret; nil for the default
          # @return [Class, nil] the TLS adapter that serves it
          def adapter(implementation = nil)
            registry = Aethor::Adapters::Registry
            return registry.default_adapter(:tls) unless implementation

            registry.all(:tls).find { |candidate| candidate.tls_id == implementation.to_sym }
          end

          # @param graph [Graph::Graph]
          # @return [Class, nil] the TLS adapter of the graph, when it has TLS
          def adapter_of(graph)
            policy = TlsPolicy.from_graph(graph)
            policy && adapter(policy.implementation)
          end

          # @return [String] the command of the default TLS adapter
          def tool_name
            adapter.command
          end

          # @return [Boolean]
          def tool_available?
            adapter.available?
          end

          # @return [Boolean]
          def ca_trusted?
            adapter.ca_trusted?
          end

          # Installs the local CA into the OS trust store when needed.
          #
          # @return [Symbol] +:installed+ or +:already_trusted+
          # @raise [NetworkingError]
          def install_ca
            raise NetworkingError, ["#{tool_name} is not available"] unless tool_available?
            return :already_trusted if ca_trusted?

            run_install
            :installed
          end

          # @return [String]
          def ca_install_preamble
            os_key = Support::HostOs.os_key == :macos ? :macos : :linux
            I18n.t("pipeline.networking.tls_provisioner.ca_install_preamble.#{os_key}")
          end

          # @return [void]
          # @raise [NetworkingError]
          def run_install
            return if adapter.install_ca(preamble: ca_install_preamble)

            raise NetworkingError, ["#{tool_name} -install failed; run it manually to trust the local CA"]
          end

          private :run_install
        end

        # @param policy [TlsPolicy]
        # @param tls [TlsMode]
        def initialize(policy, tls: TlsMode::PROVISION)
          @policy = policy
          @tls = tls
        end

        # @return [Boolean]
        # @raise [NetworkingError]
        def provision
          adapter = policy_adapter
          raise NetworkingError, ["#{adapter.command} is not available"] unless adapter.available?

          maybe_install_local_ca
          ensure_certificate_material(adapter)
          true
        end

        private

        attr_reader :policy, :tls

        def policy_adapter
          implementation = policy.implementation
          self.class.adapter(implementation) ||
            raise(NetworkingError, ["unsupported TLS implementation #{implementation}"])
        end

        def maybe_install_local_ca
          return unless tls.install_ca?

          self.class.install_ca
        end

        def ensure_certificate_material(adapter)
          return if CurrentMaterial.new(policy).current?

          MaterialWriter.new(policy, adapter).call
        end

        # Whether on-disk TLS files are reusable for the active policy.
        class CurrentMaterial
          # @param policy [TlsPolicy]
          def initialize(policy)
            @policy = policy
          end

          # @return [Boolean]
          def current?
            exist? && valid_pem? && names_stamp_matches?
          end

          private

          attr_reader :policy

          def exist?
            policy.cert_file.file? && policy.key_file.file?
          end

          def valid_pem?
            policy.cert_file.read.include?("BEGIN CERTIFICATE") &&
              policy.key_file.read.match?(/BEGIN (?:.* )?PRIVATE KEY/)
          end

          def names_stamp_matches?
            path = policy.names_file
            return false unless path.file?

            path.read.split("\n").reject(&:empty?) == policy.certificate_names
          end
        end

        # Writes certificate files and the certificate configuration of the ingress adapter.
        class MaterialWriter
          # @param policy [TlsPolicy]
          # @param adapter [Class] the TLS adapter of the policy
          def initialize(policy, adapter)
            @policy = policy
            @adapter = adapter
          end

          # @return [void]
          # @raise [NetworkingError]
          def call
            write_certificates
            write_names_stamp
            write_dynamic_tls_config
          end

          private

          attr_reader :policy, :adapter

          def write_certificates
            cert_file = policy.cert_file
            cert_file.dirname.mkpath
            if adapter.write_certificate(cert_file:, key_file: policy.key_file, names: policy.certificate_names)
              return
            end

            raise NetworkingError, ["#{adapter.command} failed to write certificate material"]
          end

          def write_names_stamp
            policy.names_file.write("#{policy.certificate_names.join("\n")}\n")
          end

          def write_dynamic_tls_config
            config = ingress_certificate_config
            return if config.empty?

            path = policy.dynamic_tls_file
            path.dirname.mkpath
            path.write(YAML.dump(config))
          end

          def ingress_certificate_config
            ingress = policy.ingress
            return {} unless ingress

            Aethor::Adapters::Hooks.call(IngressAdapters.fetch(ingress), :certificate_config) || {}
          end
        end
      end
    end
  end
end
