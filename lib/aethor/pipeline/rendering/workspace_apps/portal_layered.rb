# frozen_string_literal: true

require_relative "portal_layering"
require_relative "portal_ordering"
require_relative "portal_positioning"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # The layered placement of the apps portal graph (the Sugiyama method of hierarchical drawing):
        # where the cards start and which way each link runs, in rows, links running down.
        #
        # Each group of linked cards is laid out in rows ({PortalLayering}), ordered so that its links
        # cross as little as they can ({PortalOrdering}) and spread so that each card sits near what it
        # links to ({PortalPositioning}); the groups sit side by side, the one with microservices first.
        # A card with no link takes the free place on the emptiest row, next to the others.
        #
        # Places are in card widths along a row and in rows down; the page turns them into pixels.
        module PortalLayered
          GROUP_GAP = 1.0

          # The order of the groups: the one with microservices first, then the larger ones, then graph order.
          module GroupOrder
            module_function

            # @param group [Array<String>]
            # @param apps [Array<String>] the microservices of the graph
            # @param index [Integer] where the group starts in the graph
            # @return [Array<Integer>]
            def key(group, apps, index) = [group.intersect?(apps) ? 0 : 1, -group.size, index]
          end

          # The groups of linked cards of a graph, and the cards with no link.
          class Groups
            # @param graph [#nodes, #edges]
            def initialize(graph)
              nodes = graph.nodes
              @ids = nodes.map(&:id)
              @apps = nodes.select { |node| node.kind == :app }.map(&:id)
              @pairs = graph.edges.each_with_index.map do |edge, index|
                PortalLayering::Pair.new(index:, source: edge.source, target: edge.target)
              end
            end

            # @return [Array<Array(Array<String>, Array<PortalLayering::Pair>)>] the cards and links of each
            #   group, the one with microservices first, then the larger ones
            def linked
              sorted = components.sort_by.with_index { |group, index| GroupOrder.key(group, @apps, index) }
              sorted.map { |group| [@ids & group, pairs_in(group)] }
            end

            # @return [Array<String>] the cards with no link, in graph order
            def alone = @ids - linked_ids

            # @return [Hash{String => Integer}] where each card is in the graph
            def priority = @ids.each_with_index.to_h

            private

            def linked_ids = @ids & @pairs.flat_map(&:ends)

            def pairs_in(group) = @pairs.select { |pair| group.include?(pair.source) }

            def components(rest = linked_ids)
              return [] if rest.empty?

              group = reach(rest.first(1))
              [group, *components(rest - group)]
            end

            def reach(found)
              more = @pairs.select { |pair| pair.touches?(found) }.flat_map(&:ends).uniq - found
              more.empty? ? found : reach(found + more)
            end
          end

          # One group laid out: the place of each card and point, and the points of each link.
          class Group
            # @param ids [Array<String>]
            # @param pairs [Array<PortalLayering::Pair>]
            # @param priority [Hash{String => Integer}]
            def initialize(ids, pairs, priority)
              rank = PortalLayering::Ranking.new(ids, pairs).call
              @rank, @chains = PortalLayering::Chains.new(rank, pairs).call
              @priority = priority
            end

            # @return [Hash{String => Array(Float, Integer)}] column and row of every card and point, the leftmost at 0
            def places
              rows = PortalOrdering::Ordering.new(@rank, @chains, order).call
              columns = PortalPositioning::Positioning.new(rows, PortalOrdering::Segments.new(@rank, @chains)).call
              columns.to_h { |key, column| [key, [column, @rank.fetch(key)]] }
            end

            # @return [Hash{Integer => Array<String>}] the cards and points of each link, by link index
            attr_reader :chains

            private

            # A point of a link starts on its row where the card it leaves is in the graph.
            def order = @rank.keys.to_h { |key| [key, @priority.fetch(key) { source_priority(key) }] }

            def source_priority(point) = @priority.fetch(@chains.fetch(point[1..].to_i).first)
          end

          # Where cards with no link go.
          module Spots
            module_function

            # With nothing placed, the cards fill rows twice as wide as they are tall.
            #
            # @param ids [Array<String>]
            # @return [Hash{String => Array(Float, Integer)}]
            def grid(ids)
              columns = Math.sqrt(2 * ids.size).ceil
              ids.each_with_index.to_h { |id, index| [id, [(index % columns).to_f, index / columns]] }
            end

            # @param taken [Array<Float>] the places used on a row
            # @param span [Array<Float>] the leftmost and rightmost places of the graph
            # @return [Float] beside the row, on the right when it fits in the graph or the left does not
            def beside(taken, span)
              right = taken.max + 1
              left = taken.min - 1
              right <= span.last || left < span.first ? right : left
            end
          end

          # Cards with no link: each one goes on the row with fewest cards, beside the others.
          class Orphans
            # @param places [Hash{String => Array(Float, Integer)}] the cards and points already placed
            def initialize(places)
              spots = places.values
              @rows = spots.group_by(&:last).transform_values { |row| row.map(&:first) }
              @span = spots.map(&:first).minmax
            end

            # @param ids [Array<String>]
            # @return [Hash{String => Array(Float, Integer)}]
            def place(ids) = @rows.empty? ? Spots.grid(ids) : ids.to_h { |id| [id, next_spot] }

            private

            def next_spot
              row, taken = @rows.min_by { |index, columns| [columns.size, index] }
              column = Spots.beside(taken, @span)
              taken << column
              [column, row]
            end
          end

          # Lays out a whole graph: its groups side by side, then the cards with no link.
          class Builder
            # @param graph [#nodes, #edges]
            def initialize(graph)
              @graph = graph
              @groups = Groups.new(graph)
              @places = {}
              @chains = {}
            end

            # @return [Layout]
            def call
              priority = @groups.priority
              @groups.linked.each { |ids, pairs| add(Group.new(ids, pairs, priority)) }
              @places.merge!(Orphans.new(@places).place(@groups.alone))
              Layout.new(positions:, routes:)
            end

            private

            # A group goes to the right of the ones before it.
            def add(group)
              offset = next_offset
              group.places.each { |key, (column, row)| @places[key] = [column + offset, row] }
              @chains.merge!(group.chains)
            end

            def next_offset
              return 0.0 if @places.empty?

              @places.values.map(&:first).max + GROUP_GAP + PortalPositioning::Room::CARD
            end

            def positions = @places.slice(*@graph.nodes.map(&:id))

            def routes = @graph.edges.each_index.map { |index| route(index) }

            def route(index) = @chains.fetch(index).map { |key| @places.fetch(key) }
          end

          # The place of every card and the points of every link.
          Layout = Data.define(:positions, :routes) do
            class << self
              # @param graph [#nodes, #edges]
              # @return [Layout]
              def build(graph) = Builder.new(graph).call
            end

            # @return [Hash] column and row of each card, and those of each point of each link, as the page reads them
            def to_h = { nodes: positions, routes: }
          end
        end
      end
    end
  end
end
