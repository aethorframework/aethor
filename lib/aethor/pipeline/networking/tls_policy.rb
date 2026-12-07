# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Networking
      # TLS material locations and domain coverage derived from the graph.
      TlsPolicy = Data.define(:implementation, :domain, :cert_file, :key_file, :dynamic_tls_file, :ingress) do
        # @param ingress [String, nil] the +network.ingress+ value, which tells the ingress adapter to write
        #   its own certificate configuration
        def initialize(ingress: nil, **fields)
          super
        end

        class << self
          # @param graph [Graph::Graph]
          # @return [TlsPolicy, nil]
          def from_graph(graph)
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
            )
          end
        end

        # @return [Array<String>]
        def certificate_names
          ["*.#{domain}", domain]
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
