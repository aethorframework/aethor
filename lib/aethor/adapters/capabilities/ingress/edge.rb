# frozen_string_literal: true

module Aethor
  module Adapters
    module Capabilities
      module Ingress
        # What an ingress adapter needs to run as the edge: one entry on the host's ports 80 and 443, outside every
        # workspace, in front of the ingress of each, and on a port per protocol it routes by name. The optional hooks
        # +edge_service+ and +edge_config+ of an adapter take these values.
        #
        # A protocol is named by the module that speaks it, such as +postgres+. The adapter knows how to route each
        # protocol it supports by name (how the client asks for TLS, what it negotiates) and raises ArgumentError for
        # one it does not.
        module Edge
          # Where the edge's container finds its files, how it reaches the host, and where it listens.
          #
          # @!attribute certs_dir [String] the host directory with +tls.pem+, +tls-key.pem+ and +dynamic/+, laid out
          #   like a workspace's +certs/+
          # @!attribute extra_hosts [Array<String>] Compose +extra_hosts+ entries, such as
          #   +host.docker.internal:host-gateway+ where Docker does not provide the name
          # @!attribute listeners [Hash{String => Integer}] each protocol the edge routes by name ({Routes#by_name}) to
          #   the host port it listens on for it
          Mounts = Data.define(:certs_dir, :extra_hosts, :listeners) do
            # @param certs_dir [String]
            # @param extra_hosts [Array<String>]
            # @param listeners [Hash{String => Integer}]
            def initialize(certs_dir:, extra_hosts: [], listeners: {})
              super
            end
          end

          # What the edge routes.
          #
          # @!attribute passthrough [Hash{String => String}] each workspace's domain to the address of its ingress
          #   (+host:port+): the domain and its subdomains go there by SNI, TLS untouched
          # @!attribute terminated [Array<String>] hosts whose TLS the edge terminates itself, offering only
          #   +http/1.1+, ahead of any passthrough
          # @!attribute terminated_address [String, nil] the +host:port+ those hosts go to
          # @!attribute by_name [Hash{String => Hash{String => String}}] each protocol to its host names, such as
          #   +postgres.cart.localhost+, and the address (+host:port+) each one goes to: on the protocol's listener
          #   the edge terminates TLS by that name and passes the plain protocol on, so the service needs no TLS
          Routes = Data.define(:passthrough, :terminated, :terminated_address, :by_name) do
            # @param passthrough [Hash{String => String}]
            # @param terminated [Array<String>]
            # @param terminated_address [String, nil]
            # @param by_name [Hash{String => Hash{String => String}}]
            def initialize(passthrough: {}, terminated: [], terminated_address: nil, by_name: {})
              super
            end

            # @return [Boolean] whether the edge terminates TLS for some host
            def terminates?
              !(terminated.empty? || terminated_address.to_s.empty?)
            end
          end
        end
      end
    end
  end
end
