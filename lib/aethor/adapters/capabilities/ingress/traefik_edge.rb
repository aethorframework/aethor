# frozen_string_literal: true

module Aethor
  module Adapters
    module Capabilities
      module Ingress
        # Traefik as the edge ({Edge}): TCP routers on +websecure+ that pass each workspace's TLS through by SNI, and
        # one that terminates TLS for the given hosts with options that offer only +http/1.1+ (a TCP router forwards
        # the bytes as they come, so a client that negotiated HTTP/2 would send frames an HTTP/1 server cannot read).
        # Port 80 only redirects to 443. Its files are laid out like a workspace's +certs/+.
        module TraefikEdge
          DYNAMIC_DIR = "/certs/dynamic"
          TLS_OPTIONS = "edge-terminated"
          TERMINATED = "edge-terminated"
          # The terminated hosts win over the passthrough of the domain they belong to.
          PRIORITY = { terminated: 100, passthrough: 10 }.freeze
          COMMAND = [
            "--entrypoints.web.address=:80",
            "--entrypoints.websecure.address=:443",
            "--entrypoints.web.http.redirections.entrypoint.to=websecure",
            "--entrypoints.web.http.redirections.entrypoint.scheme=https",
            "--providers.file.directory=#{DYNAMIC_DIR}".freeze,
            "--providers.file.watch=true",
          ].freeze

          module_function

          # @param mounts [Edge::Mounts]
          # @param image [String]
          # @return [Hash] the Compose service of the edge
          def service(mounts, image:)
            service = {
              "image" => image,
              "restart" => "unless-stopped",
              "command" => COMMAND.dup,
              "ports" => %w[80:80 443:443],
              "volumes" => ["#{mounts.certs_dir}:/certs:ro"],
            }
            extra_hosts = mounts.extra_hosts
            extra_hosts.empty? ? service : service.merge("extra_hosts" => extra_hosts.dup)
          end

          # @param routes [Edge::Routes]
          # @param certificates [Hash] the adapter's +certificate_config+
          # @return [Hash] the dynamic configuration of the edge
          def config(routes, certificates)
            tcp = tcp_routes(routes)
            routes.terminates? ? { "tls" => terminated_tls(certificates), "tcp" => tcp } : { "tcp" => tcp }
          end

          def tcp_routes(routes)
            tcp = { "routers" => {}, "services" => {} }
            routes.passthrough.each { |domain, address| passthrough(tcp, domain, address) }
            terminate(tcp, routes) if routes.terminates?
            tcp
          end

          # The certificate and the options that offer only HTTP/1.1.
          def terminated_tls(certificates)
            certificates.fetch("tls", {}).merge("options" => { TLS_OPTIONS => { "alpnProtocols" => ["http/1.1"] } })
          end

          def passthrough(tcp, domain, address)
            name = "workspace-#{domain.gsub(/[^a-zA-Z0-9-]/, "-")}"
            tcp["routers"][name] = router(
              "HostSNI(`#{domain}`) || HostSNIRegexp(`^.+\\.#{Regexp.escape(domain)}$`)",
              :passthrough,
            ).merge("service" => name, "tls" => { "passthrough" => true })
            tcp["services"][name] = balancer(address)
          end

          def terminate(tcp, routes)
            rule = routes.terminated.map { |host| "HostSNI(`#{host}`)" }.join(" || ")
            tcp["routers"][TERMINATED] = router(rule, :terminated).merge(
              "service" => TERMINATED,
              "tls" => { "options" => TLS_OPTIONS },
            )
            tcp["services"][TERMINATED] = balancer(routes.terminated_address)
          end

          def router(rule, kind)
            { "rule" => rule, "priority" => PRIORITY.fetch(kind), "entryPoints" => ["websecure"] }
          end

          def balancer(address)
            { "loadBalancer" => { "servers" => [{ "address" => address }] } }
          end

          private_class_method :tcp_routes, :terminated_tls, :passthrough, :terminate, :router, :balancer
        end
      end
    end
  end
end
