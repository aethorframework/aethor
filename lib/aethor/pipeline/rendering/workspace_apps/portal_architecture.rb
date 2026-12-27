# frozen_string_literal: true

require "json"

require_relative "../../modules/registry"
require_relative "../../networking/ingress_wiring"
require_relative "../../networking/schema"
require_relative "portal_layouts"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # Architecture graph of the apps portal: the workspace apps and the active capabilities, joined by
        # the relations the rendered Compose document and the module manifests actually declare.
        #
        # Nothing is declared by hand. An app uses a capability when the environment aethor injects into
        # its service holds that capability's variable (+DATABASE_URL+ for +database+) or when its service
        # +depends_on+ the adapter. The ingress routes to every service with a route. A capability
        # requires what its manifest lists under +dependencies+.
        module PortalArchitecture
          # Environment variables that point an app at a capability.
          CAPABILITY_VARIABLES = {
            "AWS_ENDPOINT_URL_S3" => "storage",
            "CONSUL_HTTP_ADDR" => "discovery",
            "DATABASE_URL" => "database",
            "OTEL_EXPORTER_OTLP_ENDPOINT" => "tracing",
            "RABBITMQ_URL" => "messaging",
            "REDIS_URL" => "cache",
            "SMTP_ADDRESS" => "mail",
          }.freeze

          # Edge labels and the ingress adapter.
          module Labels
            DEPENDS_ON = "depends_on"
            ROUTES = "HTTPS"
            REQUIRES = "requires"
          end

          # A box of the graph, the id of the card it stands for. +kind+ is +:app+ or +:capability+;
          # +capability+ is what a capability card provides (+"database"+), nil for an app.
          Node = Data.define(:id, :kind, :capability) do
            # @param id [String]
            # @param kind [Symbol]
            # @param capability [String, nil]
            def initialize(id:, kind:, capability: nil) = super

            class << self
              # @param app [#name]
              # @return [String] the id of the node of a workspace app
              def app_id(app) = "app:#{app.name}"
            end
          end

          # The kinds of link, as the page draws and the legend names them.
          KINDS = %w[traffic uses requires].freeze

          # A link from +source+ to +target+. +kind+ is +:traffic+, +:uses+ or +:requires+.
          Edge = Data.define(:source, :target, :label, :kind) do
            # @return [Array<String>] source and target
            def pair = [source, target]
          end

          # Nodes and edges, ready for the portal.
          Graph = Data.define(:nodes, :edges) do
            # @return [Boolean]
            def empty? = nodes.empty?

            # The nodes and edges, and the graph laid out with every preset of {PortalLayouts}.
            #
            # @return [String] JSON that is safe inside an HTML +script+ element
            def to_json_script
              data = to_h.transform_values { |items| items.map(&:to_h) }
              JSON.generate(data.merge(layouts: PortalLayouts.lay_out(self))).gsub("<", "\\u003c")
            end
          end

          EMPTY = Graph.new(nodes: [].freeze, edges: [].freeze)

          # Everything the graph is built from.
          #
          # +services+ is the Compose services hash, +apps+ the workspace apps (each has a +name+),
          # +modules+ the active module names.
          Source = Data.define(:services, :apps, :modules, :registry)

          module_function

          # @param source [Source]
          # @return [Graph]
          def build(source)
            Builder.new(source).graph
          end

          # What one Compose service declares about its wiring.
          class Wiring
            # @param service [Hash]
            def initialize(service = {})
              @service = service
            end

            # @return [Array<String>] names of the injected environment variables
            def variables
              environment = field(:environment)
              names = if environment.is_a?(Hash)
                environment.keys
              else
                Array(environment).map { |pair| pair.to_s.split("=").first }
              end
              names.map(&:to_s)
            end

            # @return [Array<String>] names of the services it depends on
            def depends_on
              dependencies = field(:depends_on)
              (dependencies.is_a?(Hash) ? dependencies.keys : Array(dependencies)).map(&:to_s)
            end

            # @return [Boolean] whether the service declares an ingress route
            def routed?
              field(Networking::IngressWiring::ROUTE_KEY) ? true : false
            end

            private

            attr_reader :service

            def field(key)
              service[key.to_sym] || service[key.to_s]
            end
          end

          # An active adapter and what its manifest says about it.
          Adapter = Data.define(:name, :provides, :needs_modules, :needs_capabilities) do
            class << self
              # @param document [Modules::Document]
              # @return [Adapter]
              def from(document)
                needs = document.dependencies
                new(
                  name: document.metadata.name,
                  provides: document.capabilities.provides,
                  needs_modules: Array(needs.modules),
                  needs_capabilities: Array(needs.capabilities),
                )
              end
            end

            # @param capability [String]
            # @return [Boolean]
            def provides?(capability) = provides.include?(capability)

            # @return [Node]
            def node = Node.new(id: name, kind: :capability, capability: provides.first)

            # @param active [Adapters]
            # @return [Array<Edge>] this adapter to the active adapters its manifest requires
            def requirements(active)
              direct = needs_modules & active.names
              provided = needs_capabilities.flat_map { |capability| active.providing(capability) }
              (direct + provided)
                .uniq
                .map { |target| Edge.new(source: name, target:, label: Labels::REQUIRES, kind: :requires) }
            end
          end

          # The active adapters, by capability.
          class Adapters
            # @param adapters [Array<Adapter>] the active adapters
            def initialize(adapters)
              @adapters = adapters
            end

            # @return [Array<String>]
            def names = adapters.map(&:name)

            # @param capability [String]
            # @return [Array<String>] active adapters providing it
            def providing(capability)
              adapters.select { |adapter| adapter.provides?(capability) }.map(&:name)
            end

            # @return [Array<Adapter>] adapters that provide a capability
            def providers = adapters.reject { |adapter| adapter.provides.empty? }

            # @return [Array<Edge>] each adapter to the active adapters its manifest requires
            def requirements = adapters.flat_map { |adapter| adapter.requirements(self) }

            private

            attr_reader :adapters
          end

          # Joins the edges that link the same pair.
          module Edges
            module_function

            # @param source [String] node id of the app
            # @param targets [Array<String>]
            # @param label [String]
            # @return [Array<Edge>]
            def uses(source, targets, label)
              targets.map { |target| Edge.new(source:, target:, label:, kind: :uses) }
            end

            # Variable labels win over +depends_on+ when both explain the same link.
            #
            # @param edges [Array<Edge>]
            # @return [Array<Edge>]
            def merge(edges)
              edges.group_by(&:pair).map do |(from, to), group|
                labels = group.map(&:label).uniq
                labels -= [Labels::DEPENDS_ON] if labels.size > 1
                Edge.new(source: from, target: to, label: labels.join(", "), kind: group.first.kind)
              end
            end
          end

          # Builds the nodes and edges.
          class Builder
            # @param source [Source]
            def initialize(source)
              @source = source
              active = source.registry.all.select { |document| source.modules.include?(document.metadata.name) }
              @adapters = Adapters.new(active.map { |document| Adapter.from(document) })
              @wiring = source.services.to_h { |key, service| [key.to_s, Wiring.new(service)] }
            end

            # @return [Graph]
            def graph
              Graph.new(
                nodes: app_nodes + capability_nodes,
                edges: Edges.merge(traffic + uses + adapters.requirements),
              )
            end

            private

            attr_reader :source, :adapters, :wiring

            # @return [Array<Node>]
            def app_nodes = source.apps.map { |app| Node.new(id: Node.app_id(app), kind: :app) }

            # @return [Array<Node>]
            def capability_nodes = adapters.providers.map(&:node)

            # @return [Array<Edge>] the ingress to every app it routes
            def traffic
              ingress = adapters.names.find { |name| Networking::Schema.ingress_module?(name) }
              return [] unless ingress

              routed_apps.map { |app| Edge.new(source: ingress, target: app, label: Labels::ROUTES, kind: :traffic) }
            end

            # @return [Array<String>] the node ids of the apps the ingress routes
            def routed_apps
              source.apps.select { |app| wiring_of(app).routed? }.map { |app| Node.app_id(app) }
            end

            # @return [Array<Edge>] each app to the adapters its service is wired to
            def uses
              source.apps.flat_map { |app| variable_edges(app) + dependency_edges(app) }
            end

            def variable_edges(app)
              wired = wiring_of(app).variables.select { |variable| CAPABILITY_VARIABLES.key?(variable) }
              wired.flat_map do |variable|
                Edges.uses(Node.app_id(app), adapters.providing(CAPABILITY_VARIABLES.fetch(variable)), variable)
              end
            end

            def dependency_edges(app)
              names = wiring_of(app).depends_on & adapters.names
              Edges.uses(Node.app_id(app), names, Labels::DEPENDS_ON)
            end

            def wiring_of(app) = wiring.fetch(app.name.to_s) { Wiring.new }
          end
        end
      end
    end
  end
end
