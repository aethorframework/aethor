# frozen_string_literal: true

require_relative "../service"
require_relative "edge"
require_relative "traefik_edge"
require_relative "traefik_service"

module Aethor
  module Adapters
    module Capabilities
      module Ingress
        # Traefik through its Docker provider: routers on the +websecure+ entrypoint with TLS.
        class Traefik < Service
          # The image of +compose/traefik.compose.yml+, which the edge runs too.
          IMAGE = "traefik:v3"
          ENTRYPOINT = "websecure"
          DASHBOARD_ROUTER = "dashboard"
          DASHBOARD_SERVICE = "api@internal"
          # What the ingress service sees inside its container.
          CONTAINER = {
            cert_file: "/certs/tls.pem",
            key_file: "/certs/tls-key.pem",
          }.freeze

          class << self
            # @return [String]
            def ingress_id
              "traefik"
            end

            # @return [String]
            def module_name = ingress_id

            # @return [Integer] its dashboard
            def port = 8080

            # @return [Boolean]
            def routed? = true

            # Points the Docker socket mount of the ingress service at +socket+.
            #
            # @param service [Hash] the Compose service of the ingress
            # @param socket [String] the socket of the active Docker context
            # @return [void]
            def use_docker_socket(service, socket)
              TraefikService.use_docker_socket(service, socket)
            end

            # Makes the Docker provider watch the Compose network named +network+, and only the containers of the
            # Compose project of that name ({TraefikService}).
            #
            # @param service [Hash] the Compose service of the ingress
            # @param network [String] the workspace namespace: its Compose network and project
            # @return [void]
            def join_network(service, network)
              TraefikService.join_network(service, network)
            end

            # Routes every TCP connection on the route's port of the ingress to +target+ ({TraefikService}).
            #
            # @param ingress [Hash] the Compose service of the ingress
            # @param target [Hash] the Compose service routed to
            # @param route [#name, #port]
            # @return [void]
            def tcp_route(ingress, target, route)
              TraefikService.tcp_route(ingress, target, route)
            end

            # The Compose service of the edge in front of the workspaces ({TraefikEdge}).
            #
            # @param mounts [Edge::Mounts]
            # @return [Hash]
            def edge_service(mounts)
              TraefikEdge.service(mounts, image: IMAGE)
            end

            # The dynamic configuration of the edge: what it passes through and what it terminates.
            #
            # @param routes [Edge::Routes]
            # @return [Hash]
            def edge_config(routes)
              TraefikEdge.config(routes, certificate_config)
            end

            # The protocols the edge routes by name ({Edge::Routes#by_name}), named by the module that speaks each.
            #
            # @return [Array<String>]
            def edge_protocols
              TraefikEdge::PROTOCOLS.keys
            end

            # @return [Hash] the dynamic configuration that makes the ingress serve the certificate
            def certificate_config
              {
                "tls" => {
                  "certificates" => [
                    {
                      "certFile" => CONTAINER[:cert_file],
                      "keyFile" => CONTAINER[:key_file],
                    },
                  ],
                },
              }
            end

            # @param name [String] router and service name (unique per stack)
            # @param host [String]
            # @param port [Integer, String]
            # @return [Hash{String => String}]
            def route_labels(name:, host:, port:)
              router_labels(name, host).merge("traefik.http.services.#{name}.loadbalancer.server.port" => port.to_s)
            end

            # @param host [String]
            # @return [Hash{String => String}]
            def dashboard_labels(host:)
              router_labels(DASHBOARD_ROUTER, host)
                .merge("traefik.http.routers.#{DASHBOARD_ROUTER}.service" => DASHBOARD_SERVICE)
            end

            private

            def router_labels(router, host)
              {
                "traefik.enable" => "true",
                "traefik.http.routers.#{router}.rule" => "Host(`#{host}`)",
                "traefik.http.routers.#{router}.entrypoints" => ENTRYPOINT,
                "traefik.http.routers.#{router}.tls" => "true",
              }
            end
          end
        end
      end
    end
  end
end
