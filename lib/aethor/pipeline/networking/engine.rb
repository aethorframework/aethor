# frozen_string_literal: true

require_relative "../modules/registry"
require_relative "ingress_host"
require_relative "ingress_wiring"
require_relative "errors"
require_relative "service_discovery"
require_relative "tls_mode"
require_relative "tls_policy"
require_relative "tls_provisioner"
require_relative "validator"

module Aethor
  module Pipeline
    module Networking
      # Orchestrates networking validation, TLS provisioning, and ingress wiring.
      class Engine
        class << self
          # @param graph [Graph::Graph]
          # @param registry [Modules::Registry, nil]
          # @return [void]
          # @raise [NetworkingError]
          def validate(graph)
            errors = Validator.validate(graph)
            return if errors.empty?

            raise NetworkingError, errors
          end

          # @param graph [Graph::Graph]
          # @param tls [TlsMode] +TlsMode::TRUST+ also installs the local CA of the TLS adapter
          # @param hosts [Array<String>] the hosts the ingress routes ({IngressHosts}), which the certificate names
          # @return [Boolean]
          def provision_tls(graph, tls: TlsMode::PROVISION, hosts: [])
            policy = TlsPolicy.from_graph(graph, hosts:)
            return false unless policy

            TlsProvisioner.provision(policy, tls:)
          end

          # Fits the Compose service of the ingress to this machine (see {IngressHost}).
          #
          # @param compose [Hash]
          # @param graph [Graph::Graph]
          # @param host [IngressHost]
          # @return [Hash]
          def fit_ingress(compose:, graph:, host:)
            host.fit(compose, graph.node("network:platform")&.payload)
          end

          # @param compose [Hash]
          # @param graph [Graph::Graph]
          # @param registry [Modules::Registry, nil]
          # @return [Hash]
          def wire_ingress(compose:, graph:, registry: nil)
            registry ||= Modules::Registry.load
            endpoints = ServiceDiscovery.endpoints(graph:, registry:)
            network = graph.node("network:platform")&.payload
            IngressWiring.apply(compose, endpoints:, network:)
          end
        end
      end
    end
  end
end
