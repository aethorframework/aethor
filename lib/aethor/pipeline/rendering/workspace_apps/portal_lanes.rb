# frozen_string_literal: true

require "i18n"

require_relative "portal_layered"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # A placement of the apps portal graph in lanes: one row for each role (the edge of the stack, the
        # microservices, the data they keep, what watches them), each card in the lane of what it
        # provides, and a band behind each lane with its name. Inside a lane the cards keep the order the
        # layered layout gives them, so links cross as little as there.
        module PortalLanes
          SCOPE = "pipeline.rendering.workspace_apps.portal_lanes"

          # A lane: its name and the capabilities whose cards go in it. The lane of the microservices
          # takes the apps.
          Lane = Data.define(:name, :capabilities, :apps) do
            # @param node [#kind, #capability]
            # @return [Boolean]
            def takes?(node) = node.kind == :app ? apps : capabilities.include?(node.capability)

            # @return [String] its name, as the band shows it
            def label = I18n.t("#{SCOPE}.#{name}")
          end

          # The lanes from the top. A card whose capability no lane names goes in +platform+.
          LANES = [
            Lane.new(name: "edge", capabilities: %w[ingress gateway tls discovery], apps: false),
            Lane.new(name: "services", capabilities: [], apps: true),
            Lane.new(name: "data", capabilities: %w[database cache messaging storage mail], apps: false),
            Lane.new(name: "observability", capabilities: %w[metrics dashboards tracing tracing_backend], apps: false),
          ].freeze
          OTHER = Lane.new(name: "platform", capabilities: [], apps: false)

          # A card as the lanes see it: an app, or the capability it provides. The name of its lane is its
          # role, which the page also colours the card and the legend by.
          Card = Data.define(:kind, :capability)

          # The cards of the graph by lane, in the order of the layered layout.
          class Rows
            # @param graph [#nodes]
            # @param columns [Hash{String => Array(Numeric, Numeric)}] the layered place of each card
            def initialize(graph, columns)
              @columns = columns
              @lanes = graph.nodes.group_by { |node| PortalLanes.lane_of(node) }
            end

            # @return [Array<Array(Lane, Array<String>)>] each lane that has cards, from the top, with its cards
            def call = [*LANES, OTHER].filter_map { |lane| [lane, ordered(@lanes[lane])] if @lanes.key?(lane) }

            private

            def ordered(nodes) = nodes.map(&:id).sort_by { |id| @columns.fetch(id).first }
          end

          module_function

          # @param node [#kind, #capability]
          # @return [Lane] the first lane that takes it, else +platform+
          def lane_of(node) = LANES.find { |lane| lane.takes?(node) } || OTHER

          # @param kind [Symbol] +:app+ or +:capability+
          # @param capability [String, nil] what a capability card provides
          # @return [String] the role of the card: the name of its lane
          def role(kind:, capability: nil) = lane_of(Card.new(kind:, capability:)).name

          # @param roles [Array<String>] the roles the page shows
          # @return [Array<Lane>] their lanes, from the top
          def legend(roles) = [*LANES, OTHER].select { |lane| roles.include?(lane.name) }

          # The places of the cards in lanes, and the band of each lane.
          Layout = Data.define(:positions, :routes, :bands) do
            class << self
              # @param graph [#nodes, #edges]
              # @return [Layout]
              def build(graph)
                rows = Rows.new(graph, PortalLayered::Layout.build(graph).positions).call.each_with_index.to_a
                positions = rows.flat_map { |(_, ids), row| centred(ids, row) }.to_h
                new(
                  positions:,
                  routes: direct(graph, positions),
                  bands: rows.map { |(lane, _), row| { label: lane.label, row:, role: lane.name } },
                )
              end

              private

              def direct(graph, positions) = graph.edges.map { |edge| positions.values_at(edge.source, edge.target) }

              def centred(ids, row)
                middle = (ids.size - 1) / 2.0
                ids.each_with_index.map { |id, index| [id, [index - middle, row]] }
              end
            end

            # @return [Hash] the places of the cards, the routes of the links and the bands, as the page reads them
            def to_h = { nodes: positions, routes:, bands: }
          end
        end
      end
    end
  end
end
