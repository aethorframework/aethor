# frozen_string_literal: true

require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module Gateway
        # Traefik as the API gateway: a second Traefik, apart from the ingress, that answers at +api.<domain>+ and
        # sends each path of the services' OpenAPI documents to the service that declares it. Its routes are a file
        # of its own ({.route_config}), read from the directory the Compose fragment mounts; any other path is a 404.
        class Traefik < Service
          ENTRYPOINT = "web"
          PARAMETER = /\{[^}\/]+\}/

          class << self
            # @return [String]
            def gateway_id = "traefik"

            # @return [String] the catalog module (the ingress already owns +traefik+)
            def module_name = "traefik-gateway"

            # @return [String]
            def display_name = "Traefik (API gateway)"

            # @return [String] it answers at +api.<domain>+
            def subdomain = "api"

            # @return [Integer]
            def port = 80

            # @return [Boolean]
            def routed? = true

            # @param table [Aethor::Pipeline::Gateway::Table]
            # @return [Hash] the file provider's configuration: one router per path template and its methods, more
            #   literal segments first, and one service per app
            def route_config(table)
              routes = table.routes
              {
                "http" => {
                  "routers" => routes.each_with_index.to_h { |route, index| router(route, index + 1) },
                  "services" => routes.to_h { |route| backend(route) },
                },
              }
            end

            private

            def router(route, number)
              path = route.path
              service = route.service
              rule = "PathRegexp(`#{regexp(path)}`) && (#{methods(route.verbs)})"
              [
                "#{service}-#{number}",
                {
                  "rule" => rule,
                  "entryPoints" => [ENTRYPOINT],
                  "priority" => priority(path),
                  "service" => service,
                },
              ]
            end

            def backend(route)
              service = route.service
              [
                service,
                {
                  "loadBalancer" => {
                    "servers" => [
                      { "url" => "http://#{service}:#{route.port}" },
                    ]
                  },
                },
              ]
            end

            def regexp(path)
              "^#{path.split(PARAMETER, -1).map { |part| Regexp.escape(part) }.join("[^/]+")}$"
            end

            def methods(names)
              names.map { |name| "Method(`#{name.upcase}`)" }.join(" || ")
            end

            # A literal segment outranks a parameter in the same place (`/carts/new` before `/carts/{id}`).
            def priority(path)
              segments = path.split("/").reject(&:empty?)
              (segments.count { |segment| !segment.match?(PARAMETER) } * 100) + segments.size
            end
          end
        end
      end
    end
  end
end
