# frozen_string_literal: true

require_relative "../service"
require_relative "edge"
require_relative "traefik_edge"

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
            docker_socket: "/var/run/docker.sock",
            network_flag: "--providers.docker.network=",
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
              key = service.key?(:volumes) ? :volumes : "volumes"
              volumes = service[key]
              service[key] = volumes.map { |volume| mount_for(volume, socket) } if volumes.is_a?(Array)
            end

            # Makes the Docker provider watch the Compose network named +network+.
            #
            # @param service [Hash] the Compose service of the ingress
            # @param network [String]
            # @return [void]
            def join_network(service, network)
              command = service[:command] || service["command"]
              rewrite_command(service, command.map { |arg| network_flag(arg, network) }) if command.is_a?(Array)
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

            # Puts +command+ last, as the Compose file has always listed it.
            def rewrite_command(service, command)
              service.delete("command")
              service.delete(:command)
              service[:command] = command
            end

            def mount_for(volume, socket)
              mounted = CONTAINER[:docker_socket]
              volume.is_a?(String) && volume.start_with?("#{mounted}:") ? volume.sub(mounted, socket) : volume
            end

            def network_flag(arg, network)
              flag = CONTAINER[:network_flag]
              arg.is_a?(String) && arg.start_with?(flag) ? "#{flag}#{network}" : arg
            end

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
