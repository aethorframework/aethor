# frozen_string_literal: true

module Aethor
  module Adapters
    module Capabilities
      module Ingress
        # What an ingress adapter needs to run as the edge: one entry on the host's ports 80 and 443, outside every
        # workspace, in front of the ingress of each. The optional hooks +edge_service+ and +edge_config+ of an
        # adapter take these values.
        module Edge
          # Where the edge's container finds its files and how it reaches the host.
          #
          # @!attribute certs_dir [String] the host directory with +tls.pem+, +tls-key.pem+ and +dynamic/+, laid out
          #   like a workspace's +certs/+
          # @!attribute extra_hosts [Array<String>] Compose +extra_hosts+ entries, such as
          #   +host.docker.internal:host-gateway+ where Docker does not provide the name
          Mounts = Data.define(:certs_dir, :extra_hosts) do
            # @param certs_dir [String]
            # @param extra_hosts [Array<String>]
            def initialize(certs_dir:, extra_hosts: [])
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
          Routes = Data.define(:passthrough, :terminated, :terminated_address) do
            # @param passthrough [Hash{String => String}]
            # @param terminated [Array<String>]
            # @param terminated_address [String, nil]
            def initialize(passthrough: {}, terminated: [], terminated_address: nil)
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
