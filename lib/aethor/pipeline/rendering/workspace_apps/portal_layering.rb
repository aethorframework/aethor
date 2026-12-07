# frozen_string_literal: true

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # The rows of the apps portal graph: each link runs down, from the row of the card it leaves to a
        # lower row, so the ingress sits on top, the apps under it and what they use under them.
        module PortalLayering
          POINT = "~"

          # A link of the graph between two cards: its place in the list of links and its two ends.
          Pair = Data.define(:index, :source, :target) do
            # @return [Array<String>] source and target
            def ends = [source, target]

            # @return [Boolean] whether it links a card to itself
            def loop? = source == target

            # @param ids [Array<String>]
            # @return [Boolean] whether it links one of the cards
            def touches?(ids) = ends.intersect?(ids)

            # @param rank [Hash{String => Integer}] the row of each card
            # @return [Array<Array(String, Integer)>] the point it passes on each row between its cards, and that row
            def points(rank)
              Rows.between(*ends.map { |id| rank.fetch(id) }).map { |row| ["#{POINT}#{index}.#{row}", row] }
            end

            # @param rank [Hash{String => Integer}]
            # @return [Array<String>] its source, the points it passes and its target
            def chain(rank) = [source, *points(rank).map(&:first), target]
          end

          # What to do with the rows once every card has one.
          module Rows
            module_function

            # @param from [Integer]
            # @param to [Integer]
            # @return [Array<Integer>] the rows strictly between the two, from the first towards the second
            def between(from, to)
              step = to <=> from
              step.zero? ? [] : (from + step).step(to - step, step).to_a
            end

            # @param rank [Hash{String => Integer}]
            # @return [Hash{String => Integer}] the same rows, the top one being 0
            def normalize(rank)
              top = rank.values.min
              rank.transform_values { |row| row - top }
            end
          end

          # The row of each card of one group of linked cards. A card nothing points at is on the row just
          # above the highest card it points at; any other card is one row under the lowest card that
          # points at it. A link that closes a cycle is ignored for the rows.
          class Ranking
            # @param ids [Array<String>] the cards of the group, in graph order
            # @param pairs [Array<Pair>] the links among them
            def initialize(ids, pairs)
              @ids = ids
              @links = pairs.reject(&:loop?)
              @rank = {}
              @left = ids.dup
            end

            # @return [Hash{String => Integer}] the row of each card, the top row being 0
            def call
              @left -= settle(ready) until @left.empty?
              heads.each { |id| lift(id) }
              Rows.normalize(@rank)
            end

            private

            # The cards whose sources all have a row; the first card left when a cycle leaves none.
            def ready
              free = @left.select { |id| (sources_of(id) & @left).empty? }
              free.empty? ? @left.first(1) : free
            end

            def heads = @ids.select { |id| sources_of(id).empty? }

            def settle(ids) = ids.each { |id| @rank[id] = row_under(id) }

            def row_under(id) = sources_of(id).filter_map { |other| @rank[other] }.map(&:succ).max || 0

            # A card nothing points at goes down to the row above the highest card it points at.
            def lift(id)
              below = targets_of(id).map { |other| @rank.fetch(other) }.min
              @rank[id] = below - 1 if below
            end

            def sources_of(id) = @links.select { |pair| pair.target == id }.map(&:source)

            def targets_of(id) = @links.select { |pair| pair.source == id }.map(&:target)
          end

          # The way of each link through the rows it crosses: a link between rows far apart passes a
          # point on every row between them, so that it can go round the cards of those rows.
          class Chains
            class << self
              # @param key [String]
              # @return [Boolean] whether the key is a point of a link and not a card
              def point?(key) = key.start_with?(POINT)
            end

            # @param rank [Hash{String => Integer}] the row of each card
            # @param pairs [Array<Pair>]
            def initialize(rank, pairs)
              @rank = rank
              @pairs = pairs
            end

            # @return [Array(Hash{String => Integer}, Hash{Integer => Array<String>})] the row of every card
            #   and point, and the cards and points of each link, from its source to its target, by link index
            def call
              points = @pairs.flat_map { |pair| pair.points(@rank) }.to_h
              [@rank.merge(points), @pairs.to_h { |pair| [pair.index, pair.chain(@rank)] }]
            end
          end
        end
      end
    end
  end
end
