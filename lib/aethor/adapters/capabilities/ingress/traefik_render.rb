# frozen_string_literal: true

require_relative "traefik_service"

module Aethor
  module Adapters
    module Capabilities
      module Ingress
        # Turns an ingress plan ({Pipeline::Networking::IngressPlan}) into Traefik's edits of the Compose document:
        # the Docker provider on the workspace's network and socket ({TraefikService}), an HTTPS router per route on
        # the labels of its service, the dashboard's router on the ingress, and a TCP entrypoint per TCP route.
        #
        # @!attribute services [Hash] the services of the Compose document
        # @!attribute plan [Pipeline::Networking::IngressPlan]
        # @!attribute labels [#route_labels, #dashboard_labels] the adapter's label builders
        TraefikRender = Data.define(:services, :plan, :labels) do
          class << self
            # @param compose [Hash] the merged Compose document
            # @param plan [Pipeline::Networking::IngressPlan]
            # @param labels [#route_labels, #dashboard_labels]
            # @return [Hash] +compose+
            def call(compose, plan, labels:)
              new(services: Hash(compose[:services] || compose["services"]), plan:, labels:).apply
              compose
            end
          end

          # @return [void]
          def apply
            plan.routes.each { |route| route_service(route) }
            ingress = lookup(plan.ingress)
            fit(ingress) if ingress
          end

          private

          def fit(ingress)
            provider(ingress)
            dashboard(ingress)
            plan.tcp_routes.each { |route| tcp(ingress, route) }
          end

          # The Docker provider on the workspace's network and the runtime's socket.
          def provider(ingress)
            namespace = plan.namespace
            socket = plan.socket
            TraefikService.join_network(ingress, namespace) if namespace
            TraefikService.use_docker_socket(ingress, socket) if socket
          end

          def dashboard(ingress)
            host = plan.dashboard_host
            TraefikService.add_labels(ingress, labels.dashboard_labels(host:)) if host
          end

          def route_service(route)
            service = lookup(route.service_key)
            TraefikService.add_labels(service, labels.route_labels(**route.fields)) if service
          end

          def tcp(ingress, route)
            target = lookup(route.name)
            TraefikService.tcp_route(ingress, target, route) if target
          end

          def lookup(name)
            key = name.to_s
            service = services[key.to_sym] || services[key]
            service if service.is_a?(Hash)
          end
        end
      end
    end
  end
end
