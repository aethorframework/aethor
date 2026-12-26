# frozen_string_literal: true

module Aethor
  module Pipeline
    module Networking
      # What the workspace's ingress serves, in no adapter's terms: the ingress adapter's +render(compose, plan)+
      # turns it into its edits of the Compose document (labels, a command, a mounted file). Each part is optional, so
      # a stage hands the adapter only what it knows.
      #
      # @!attribute ingress [String] the Compose service of the ingress (+network.ingress+)
      # @!attribute namespace [String, nil] the workspace namespace: its Compose project and network
      # @!attribute socket [String, nil] the runtime's socket for an ingress that reads the engine
      # @!attribute routes [Array<Route>] the HTTPS hosts of the services and the port each routes to
      # @!attribute dashboard_host [String, nil] where the ingress serves its own dashboard
      # @!attribute tcp_routes [Array<#name, #port>] the modules it routes by TCP on their own port
      #   (+extension.ingress_tcp+)
      IngressPlan = Data.define(:ingress, :namespace, :socket, :routes, :dashboard_host, :tcp_routes) do
        class << self
          # @param ingress [String]
          # @param parts [Hash] any of +namespace+, +socket+, +routes+, +dashboard_host+, +tcp_routes+
          # @return [IngressPlan] with nothing to do for the parts not given
          def for(ingress, **parts)
            new(ingress:, namespace: nil, socket: nil, routes: [], dashboard_host: nil, tcp_routes: [], **parts)
          end
        end
      end

      # One HTTPS route: the Compose service, its host and the port inside the stack.
      IngressPlan::Route = Data.define(:service_key, :host, :port) do
        # @return [Hash{Symbol => Object}] +name+ (the service), +host+ and +port+
        def fields = { name: service_key.to_s, host:, port: }
      end
    end
  end
end
