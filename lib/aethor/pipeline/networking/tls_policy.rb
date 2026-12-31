# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Networking
      # TLS material locations and domain coverage derived from the graph. The certificate names the domain and each
      # host the workspace's ingress routes, and no other: a browser sends the requests of a host over a connection
      # it has open to another only when the certificate of that connection names the host too (connection
      # coalescing), so a host something in front of the workspace serves (an extension's) must not be covered.
      TlsPolicy = Data.define(:implementation, :domain, :cert_file, :key_file, :dynamic_tls_file, :ingress, :hosts) do
        # @param ingress [String, nil] the +network.ingress+ value, which tells the ingress adapter to write
        #   its own certificate configuration
        # @param hosts [Array<String>] the hosts the ingress routes; none names every host of the domain
        def initialize(ingress: nil, hosts: [], **fields)
          super
        end

        class << self
          # @param graph [Graph::Graph]
          # @param hosts [Array<String>] the hosts the ingress routes
          # @return [TlsPolicy, nil]
          def from_graph(graph, hosts: [])
            secret = graph.node("secret:tls")&.payload
            network = graph.node("network:platform")&.payload
            return unless secret && network

            new(
              implementation: secret.implementation.to_sym,
              domain: network.domain,
              cert_file: Schema.cert_file,
              key_file: Schema.key_file,
              dynamic_tls_file: Schema.dynamic_tls_file,
              ingress: network.ingress,
              hosts:,
            )
          end
        end

        # @return [Array<String>] the domain, then each host the ingress routes in order; the domain and every host
        #   of it (+*.<domain>+) when no host is known
        def certificate_names
          return ["*.#{domain}", domain] if hosts.empty?

          [domain, *(hosts.uniq.sort - [domain])]
        end

        # Stamp of SAN names next to cert material (forces regen on domain change).
        #
        # @return [Pathname]
        def names_file
          cert_file.dirname.join(Schema::CERT_NAMES_FILENAME)
        end
      end
    end
  end
end
