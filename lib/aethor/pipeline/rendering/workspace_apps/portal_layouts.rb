# frozen_string_literal: true

require_relative "portal_lanes"
require_relative "portal_layered"
require_relative "portal_routes"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # The layout presets of the apps portal graph: each is a way to lay the cards and their links out,
        # and the page offers one button per preset, the first being where it starts.
        #
        # A preset joins two pieces that are written apart, so any placement goes with any routing:
        #
        # - a placement, where the cards go: an object with +build(graph)+ (graph is a
        #   {PortalArchitecture::Graph}) that returns something whose +to_h+ is +{ nodes: { id => [column,
        #   row] }, routes: [[[column, row], ...], ...] }+, a place for every card and, for every link in the
        #   order of the graph, the places it passes from its source to its target. It may add +bands:
        #   [{ label:, row: }]+, drawn behind the rows. Places are in layout units; the {Style} turns them
        #   into pixels. {PortalLayered} (rows) and {PortalLanes} (a band per role) are the ones there are.
        # - a routing, how the links run: +route(placed)+ takes that hash and returns the routes.
        #   {PortalRoutes} has them.
        #
        # To add a preset, write the placement or the routing it needs (or neither, to join two that
        # exist), add a {Preset} to {PRESETS} with its name and style, its label under +layouts.<name>+ in
        # the apps portal locale and its icon as +templates/partials/_layout_icon_<name>.html.erb+.
        #
        # +spec/aethor/pipeline/rendering/workspace_apps/portal_layouts_spec.rb+ checks every preset
        # against this contract.
        module PortalLayouts
          # How the page draws a preset: +gap_x+ and +gap_y+ are the free pixels between two cards side by
          # side and one above the other; a row is +rise+ times a card's height and that gap; +line+ is
          # +curved+ or +straight+, how the page draws each stretch of a route.
          Style = Data.define(:gap_x, :gap_y, :rise, :line) do
            # @return [Hash] the style, as the page reads it
            def to_h = { gap: { x: gap_x, y: gap_y }, rise:, line: }
          end

          # The lines the page knows how to draw.
          LINES = %w[curved straight].freeze

          # The style of the presets in rows of cards.
          ROWS = { gap_x: 48, gap_y: 88, rise: 1.0 }.freeze

          # A preset: its name, where it puts the cards (+placement+), how its links run between them
          # (+routing+, see {PortalRoutes}) and how the page draws it.
          Preset = Data.define(:name, :placement, :routing, :style) do
            # @param graph [#nodes, #edges]
            # @return [Hash] the name, the style and the places of the graph laid out with this preset,
            #   and the bands of the placement when it has any
            def lay_out(graph)
              placed = placement.build(graph).to_h
              { name:, **style.to_h, **placed, routes: routing.route(placed) }
            end

            # @return [String] the partial of its icon
            def icon_partial = "layout_icon_#{name}"
          end

          PRESETS = [
            Preset.new(
              name: "layered",
              placement: PortalLayered::Layout,
              routing: PortalRoutes::Placed,
              style: Style.new(**ROWS, line: "curved"),
            ),
            Preset.new(
              name: "lanes",
              placement: PortalLanes::Layout,
              routing: PortalRoutes::Placed,
              style: Style.new(**ROWS, line: "curved"),
            ),
            Preset.new(
              name: "orthogonal",
              placement: PortalLayered::Layout,
              routing: PortalRoutes::Orthogonal,
              style: Style.new(**ROWS, line: "straight"),
            ),
          ].freeze

          module_function

          # @return [Array<Preset>] every preset, the one the page starts with first
          def all = PRESETS

          # @param graph [#nodes, #edges]
          # @return [Array<Hash>] the graph laid out with every preset, in order
          def lay_out(graph) = PRESETS.map { |preset| preset.lay_out(graph) }
        end
      end
    end
  end
end
