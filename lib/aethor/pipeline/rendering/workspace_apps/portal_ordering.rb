# frozen_string_literal: true

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # The order of the cards on each row of the apps portal graph, so that links cross as little as
        # they can: every card goes under the mean place of the cards it links to on the row above (a
        # sweep down), then over those on the row below (a sweep up), and the order with fewest
        # crossings wins.
        module PortalOrdering
          # Who each card or point is joined to on the next row up and the next row down.
          class Segments
            # @param rank [Hash{String => Integer}]
            # @param chains [Hash{Integer => Array<String>}]
            def initialize(rank, chains)
              @rank = rank
              @pairs =
                chains
                  .values
                  .flat_map { |chain| chain.each_cons(2).to_a }
                  .filter_map { |ends| oriented(ends) }
            end

            # @return [Array<Array<String>>] each segment as its upper end and its lower end
            attr_reader :pairs

            # @param key [String]
            # @return [Array<String>] what it is joined to on the row above
            def above(key) = @pairs.select { |_, lower| lower == key }.map(&:first)

            # @param key [String]
            # @return [Array<String>] what it is joined to on the row below
            def below(key) = @pairs.select { |upper, _| upper == key }.map(&:last)

            # @param key [String]
            # @return [Array<String>] what it is joined to, above and below
            def neighbours(key) = above(key) + below(key)

            private

            # A segment along a row joins nothing above or below, and is left out.
            def oriented(ends)
              sorted = ends.sort_by { |key| @rank.fetch(key) }
              sorted unless @rank.fetch(sorted.first) == @rank.fetch(sorted.last)
            end
          end

          # Counts the crossings of the segments between the rows of an order.
          module Crossings
            module_function

            # @param rows [Array<Array<String>>]
            # @param pairs [Array<Array<String>>] segments as upper and lower ends
            # @return [Integer]
            def count(rows, pairs)
              place = rows.flat_map { |row| row.each_with_index.to_a }.to_h
              pairs
                .map { |ends| place.values_at(*ends) }
                .combination(2)
                .count { |first, second| crossed?(first, second) }
            end

            # Two segments between the same rows cross when their ends are in opposite orders.
            def crossed?(first, second) = ((first.first - second.first) * (first.last - second.last)).negative?

            # @param keys [Array<String>]
            # @param place [Hash{String => Integer}] the place of each key on a row
            # @return [Float, nil] the mean place of the keys on that row, nil when none is on it
            def barycentre(keys, place)
              found = keys.filter_map { |key| place[key] }
              found.sum.fdiv(found.size) unless found.empty?
            end
          end

          # The order of each row.
          class Ordering
            SWEEPS = 6

            # @param rank [Hash{String => Integer}] the row of every card and point
            # @param chains [Hash{Integer => Array<String>}]
            # @param priority [Hash{String => Integer}] where each key starts on its row, lowest first
            def initialize(rank, chains, priority)
              @segments = Segments.new(rank, chains)
              @priority = priority
              @start =
                rank
                  .keys
                  .group_by { |key| rank.fetch(key) }
                  .sort
                  .map(&:last)
                  .map { |keys| starting(keys) }
            end

            # @return [Array<Array<String>>] the keys of each row, top row first, left to right
            def call = candidates.min_by.with_index { |order, index| [Crossings.count(order, @segments.pairs), index] }

            private

            # The order the rows start in, and the order after each sweep.
            def candidates
              rows = @start
              [rows] + Array.new(SWEEPS) { |sweep| rows = sweep.even? ? down(rows) : up(rows) }
            end

            def starting(keys) = keys.sort_by { |key| @priority.fetch(key) }

            def down(rows)
              before = nil
              rows.map { |row| before = arrange(row, before, :above) }
            end

            def up(rows)
              before = nil
              rows.reverse.map { |row| before = arrange(row, before, :below) }.reverse
            end

            # A row sorted by the mean place of what each key joins on the row before it in the sweep.
            def arrange(row, before, side)
              return row unless before

              place = before.each_with_index.to_h
              row
                .each_with_index
                .sort_by do |key, index|
                  [Crossings.barycentre(@segments.public_send(side, key), place) || index, index]
                end
                .map(&:first)
            end
          end
        end
      end
    end
  end
end
