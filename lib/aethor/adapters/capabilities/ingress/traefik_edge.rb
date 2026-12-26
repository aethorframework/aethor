# frozen_string_literal: true

module Aethor
  module Adapters
    module Capabilities
      module Ingress
        # Traefik as the edge ({Edge}): TCP routers on +websecure+ that pass each workspace's TLS through by SNI, and
        # one that terminates TLS for the given hosts with options that offer only +http/1.1+ (a TCP router forwards
        # the bytes as they come, so a client that negotiated HTTP/2 would send frames an HTTP/1 server cannot read).
        # Port 80 only redirects to 443. Its files are laid out like a workspace's +certs/+.
        #
        # The protocols it routes by name ({Edge::Routes#by_name}) each get an entrypoint named after the protocol,
        # where it terminates TLS by host name with options that offer the protocol's ALPN name.
        module TraefikEdge
          DYNAMIC_DIR = "/certs/dynamic"
          # The router, service and TLS options of the hosts the edge terminates.
          TERMINATED = "edge-terminated"
          # What the edge routes by name: the port inside its container and the ALPN name the TLS options offer.
          # Postgres asks for TLS in the protocol (STARTTLS), which Traefik answers on any TCP entrypoint; libpq 17
          # and later send the ALPN name +postgresql+ and drop a server that offers none they know.
          PROTOCOLS = { "postgres" => { port: 5432, alpn: "postgresql" } }.freeze
          # The terminated hosts win over the passthrough of the domain they belong to.
          PRIORITY = { terminated: 100, passthrough: 10, by_name: 10 }.freeze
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
          # @raise [ArgumentError] when a listener names a protocol the edge does not route by name
          def service(mounts, image:)
            service = {
              "image" => image,
              "restart" => "unless-stopped",
              "command" => COMMAND.dup,
              "ports" => %w[80:80 443:443],
              "volumes" => ["#{mounts.certs_dir}:/certs:ro"],
            }
            listen(service, mounts.listeners)
            extra_hosts = mounts.extra_hosts
            extra_hosts.empty? ? service : service.merge("extra_hosts" => extra_hosts.dup)
          end

          # @param routes [Edge::Routes]
          # @param certificates [Hash] the adapter's +certificate_config+
          # @return [Hash] the dynamic configuration of the edge
          # @raise [ArgumentError] when a route names a protocol the edge does not route by name
          def config(routes, certificates)
            tcp = tcp_routes(routes)
            options = tls_options(routes)
            return { "tcp" => tcp } if options.empty?

            { "tls" => certificates.fetch("tls", {}).merge("options" => options), "tcp" => tcp }
          end

          # An entrypoint per protocol, published on its port of the host.
          def listen(service, listeners)
            listeners.each do |protocol, port|
              inside = protocol_of(protocol)[:port]
              service["command"] << "--entrypoints.#{protocol}.address=:#{inside}"
              service["ports"] << "#{port}:#{inside}"
            end
          end

          def protocol_of(protocol)
            PROTOCOLS.fetch(protocol) { raise ArgumentError, "the Traefik edge does not route #{protocol} by name" }
          end

          def tls_name(protocol) = "edge-#{protocol}"

          def tcp_routes(routes)
            { "routers" => {}, "services" => {} }.tap do |tcp|
              routes.passthrough.each { |domain, address| passthrough(tcp, domain, address) }
              terminate(tcp, routes)
              by_name(tcp, routes.by_name)
            end
          end

          # The options of the TLS the edge terminates: only HTTP/1.1 for the terminated hosts, and each protocol's
          # ALPN name for the hosts routed by it.
          def tls_options(routes)
            options = {}
            options[TERMINATED] = { "alpnProtocols" => ["http/1.1"] } if routes.terminates?
            routes.by_name.each_key do |protocol|
              options[tls_name(protocol)] = { "alpnProtocols" => [protocol_of(protocol)[:alpn]] }
            end
            options
          end

          def passthrough(tcp, domain, address)
            name = "workspace-#{domain.gsub(/[^a-zA-Z0-9-]/, "-")}"
            tcp["routers"][name] =
              router("HostSNI(`#{domain}`) || HostSNIRegexp(`^.+\\.#{Regexp.escape(domain)}$`)", :passthrough)
                .merge("service" => name, "tls" => { "passthrough" => true })
            tcp["services"][name] = balancer(address)
          end

          def terminate(tcp, routes)
            return unless routes.terminates?

            rule = routes.terminated.map { |host| "HostSNI(`#{host}`)" }.join(" || ")
            tcp["routers"][TERMINATED] =
              router(rule, :terminated)
                .merge("service" => TERMINATED, "tls" => { "options" => TERMINATED })
            tcp["services"][TERMINATED] = balancer(routes.terminated_address)
          end

          # A router per host on its protocol's entrypoint, terminating TLS with that protocol's options.
          def by_name(tcp, protocols)
            protocols.flat_map { |protocol, hosts| [protocol].product(hosts.to_a) }.each do |protocol, (host, address)|
              name = "#{protocol}-#{host.gsub(/[^a-zA-Z0-9-]/, "-")}"
              tcp["routers"][name] =
                router("HostSNI(`#{host}`)", :by_name, entrypoint: protocol)
                  .merge("service" => name, "tls" => { "options" => tls_name(protocol) })
              tcp["services"][name] = balancer(address)
            end
          end

          def router(rule, kind, entrypoint: "websecure")
            { "rule" => rule, "priority" => PRIORITY.fetch(kind), "entryPoints" => [entrypoint] }
          end

          def balancer(address)
            { "loadBalancer" => { "servers" => [{ "address" => address }] } }
          end

          private_class_method :balancer,
            :by_name,
            :listen,
            :passthrough,
            :protocol_of,
            :router,
            :tcp_routes,
            :terminate,
            :tls_name,
            :tls_options
        end
      end
    end
  end
end
