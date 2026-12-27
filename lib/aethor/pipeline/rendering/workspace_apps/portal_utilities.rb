# frozen_string_literal: true

require_relative "schema"
require_relative "../../graph/service_endpoints"
require_relative "../../modules/registry"
require_relative "../../networking/endpoint"
require_relative "../../networking/schema"
require_relative "../../../extensions"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # Declarative catalog of apps-portal utility rows (membership × active modules).
        module PortalUtilities
          # One portal utility: module id, display kind, optional host TCP port.
          Entry = Data.define(:module_name, :kind, :host_port) do
            # @return [Boolean]
            def https_link?
              kind == :https_link
            end

            # @return [Integer, nil] its host port, while the stack publishes ports (the +:host_ports+ policy)
            def published_port
              host_port if Extensions.policy(:host_ports)
            end
          end

          module_function

          # The rows the portal always shows for a module that is active: the database the workspace selected, with
          # its host port, and the ingress (a link).
          #
          # @param active [Array<String>]
          # @return [Array<Entry>]
          def catalog(active)
            database = Schema::Database.adapter
            ingress = active.select { |name| Networking::Schema.ingress_module?(name) }
            [
              Entry.new(module_name: database.module_name, kind: :host_endpoint, host_port: database.host_port),
              *ingress.map { |name| Entry.new(module_name: name, kind: :https_link, host_port: nil) },
            ]
          end

          # The {catalog} rows of the active modules, then a link for every other active module
          # the ingress routes.
          #
          # @param module_names [Array<String, Symbol>]
          # @param registry [Modules::Registry]
          # @return [Array<Entry>]
          def for_modules(module_names, registry: Modules::Registry.load)
            active = module_names.map(&:to_s)
            listed = catalog(active).select { |entry| active.include?(entry.module_name) }
            listed + links(active - listed.map(&:module_name), registry)
          end

          # @param names [Array<String>]
          # @param registry [Modules::Registry]
          # @return [Array<Entry>] HTTPS links for the routable modules with a port
          def links(names, registry)
            names
              .select do |name|
                Graph::ServiceEndpoints.port(name) && Networking::Endpoint.routable_module?(name, registry:)
              end
              .map { |name| Entry.new(module_name: name, kind: :https_link, host_port: nil) }
          end
        end
      end
    end
  end
end
