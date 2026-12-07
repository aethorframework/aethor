# frozen_string_literal: true

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # How the links of the apps portal graph run between the places a placement gave the cards. A
        # routing takes the placed layout (+nodes+ and +routes+, see {PortalLayouts}) and returns the
        # routes: for every link, in the order of the graph, the places it passes from its source to its
        # target. Any routing goes with any placement.
        module PortalRoutes
          # How far apart, in card widths, two places one above the other may be and still count as aligned.
          ALIGNED = 0.25

          # The routes the placement drew, as they are.
          module Placed
            module_function

            # @param placed [Hash] +nodes+ and +routes+ of a placement
            # @return [Array<Array<Array(Numeric, Numeric)>>]
            def route(placed) = placed.fetch(:routes)
          end

          # One stretch of a route between two rows: where it starts and where it ends.
          Stretch = Data.define(:from, :to) do
            # @return [Integer] 1 when it runs down, -1 up, 0 along a row
            def direction = to.last <=> from.last

            # A stretch whose ends are almost one above the other runs straight down the column between
            # them: a jog that small would only read as a kink.
            #
            # @return [Boolean] whether it runs straight, along a row or down a column
            def straight? = direction.zero? || (from.first - to.first).abs < ALIGNED

            # @return [Array] the gap between rows it crosses: the row it ends on and its direction
            def gap = [to.last, direction]

            # What its bar belongs to: the place it reaches when other stretches reach it too, else where
            # it starts.
            #
            # @param arrivals [Hash{Array => Integer}] how many stretches reach each place
            # @return [Array]
            def bar_key(arrivals) = arrivals.fetch(to) > 1 ? [:to, to, gap] : [:from, from, gap]

            # The places after its start: its end when it is straight, else down to its bar, across and
            # down into its end.
            #
            # @param bars [Bars]
            # @return [Array<Array(Numeric, Numeric)>]
            def places(bars) = straight? ? column : elbow(bars.row(self))

            private

            # Straight: along a row, or down the column halfway between two ends almost one above the other.
            def column
              end_column = to.first
              middle = (from.first + end_column) / 2.0
              middle == end_column || direction.zero? ? [to] : [[middle, from.last + (direction * Bars::HALF_ROW)], to]
            end

            def elbow(bar) = [[from.first, bar], [to.first, bar], to]
          end

          # The bars of the stretches that cross between rows. Stretches into a card that more than one
          # stretch reaches meet on a bar of that card; the others from one place share a bar of that
          # place, so a card that links to several shows one bus. The bars of a gap are spread around its
          # middle, left to right from the top.
          class Bars
            HALF_ROW = 0.5
            SPREAD = 0.3

            # @param stretches [Array<Stretch>]
            def initialize(stretches)
              crossing = stretches.reject(&:straight?)
              @arrivals = crossing.map(&:to).tally
              @rows = crossing.group_by(&:gap).flat_map { |gap, group| Gap.spread(gap, keys(group)) }.to_h
            end

            # @param stretch [Stretch] one that crosses between rows
            # @return [Float] the row of its bar
            def row(stretch) = @rows.fetch(stretch.bar_key(@arrivals))

            private

            def keys(stretches)
              stretches.map { |stretch| stretch.bar_key(@arrivals) }.uniq.sort_by { |_, place, _| place.first }
            end
          end

          # The bars of one gap between rows, spread around its middle.
          module Gap
            module_function

            # @param gap [Array(Numeric, Integer)] the row the stretches end on and their direction
            # @param keys [Array<Array>] the bars, left to right
            # @return [Array<Array(Array, Float)>] each bar and its row
            def spread(gap, keys)
              count = keys.size
              middle = gap.first - (gap.last * Bars::HALF_ROW)
              keys.each_with_index.map { |key, index| [key, middle + offset(index, count)] }
            end

            # @return [Float] how far the bar at +index+ of +count+ is from the middle of the gap
            def offset(index, count) = count > 1 ? (index * Bars::SPREAD / (count - 1)) - (Bars::SPREAD / 2) : 0.0
          end

          # Square links: each stretch of a route between two rows goes down from where it starts, across
          # on a bar between the rows ({Bars}), and down into where it ends.
          module Orthogonal
            module_function

            # @param placed [Hash] +nodes+ and +routes+ of a placement
            # @return [Array<Array<Array(Numeric, Numeric)>>]
            def route(placed)
              split = placed.fetch(:routes).map { |route| [route.first, stretches(route)] }
              bars = Bars.new(split.flat_map(&:last))
              split.map { |start, parts| follow(start, parts, bars) }
            end

            # @param route [Array<Array(Numeric, Numeric)>]
            # @return [Array<Stretch>]
            def stretches(route) = route.each_cons(2).map { |from, to| Stretch.new(from:, to:) }

            # @return [Array<Array(Numeric, Numeric)>] the start and the places of each stretch after it
            def follow(start, parts, bars) = [start, *parts.flat_map { |part| part.places(bars) }]
          end
        end
      end
    end
  end
end
