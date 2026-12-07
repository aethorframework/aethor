# frozen_string_literal: true

require_relative "portal_layering"
require_relative "portal_ordering"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # Where each card and point of the apps portal graph sits along its row, in card widths: every key
        # goes as near as it can to the mean place of what it is joined to on the rows around it, keeping
        # the order of its row and a card's width between two cards. A link through several rows pulls
        # harder than a card, so that it stays straight.
        module PortalPositioning
          # A run of keys that sit packed together: the mean place they want, weighted.
          Block = Data.define(:mean, :weight, :size) do
            # @param other [Block] the block to its right
            # @return [Block] the two as one
            def merge(other)
              extra = other.weight
              total = weight + extra
              Block.new(mean: ((mean * weight) + (other.mean * extra)) / total, weight: total, size: size + other.size)
            end

            # @return [Array<Float>]
            def values = Array.new(size, mean)
          end

          # The places nearest to the wanted ones that never go down from left to right (pool adjacent
          # violators): a run that would go down is put at its weighted mean.
          module Isotonic
            module_function

            # @param wanted [Array<Float>]
            # @param weights [Array<Float>]
            # @return [Array<Float>]
            def fit(wanted, weights)
              blocks = wanted.zip(weights).each_with_object([]) do |(mean, weight), done|
                done << Block.new(mean:, weight:, size: 1)
                done << done.pop(2).reduce(:merge) while done.size > 1 && done[-2].mean > done[-1].mean
              end
              blocks.flat_map(&:values)
            end
          end

          # How much room each key needs on its row, how hard it pulls, and the places of a row.
          module Room
            CARD = 0.5
            POINT = 0.12
            CARD_WEIGHT = 1.0
            POINT_WEIGHT = 2.0

            module_function

            # @param key [String]
            # @return [Float] half the room the key needs
            def half(key) = PortalLayering::Chains.point?(key) ? POINT : CARD

            # @param key [String]
            # @return [Float]
            def weight(key) = PortalLayering::Chains.point?(key) ? POINT_WEIGHT : CARD_WEIGHT

            # @param row [Array<String>]
            # @return [Array<Float>] where each key would be if they were packed, the first at 0
            def packed(row)
              row
                .each_cons(2)
                .each_with_object([0.0]) do |(left, right), offsets|
                  offsets << (offsets.last + half(left) + half(right))
                end
            end

            # @param rows [Array<Array<String>>]
            # @return [Hash{String => Float}] every row packed and centred on 0
            def start(rows) = rows.flat_map { |row| centred(row) }.to_h

            # @param row [Array<String>]
            # @return [Array<Array(String, Float)>]
            def centred(row)
              offsets = packed(row)
              middle = offsets.last / 2
              row.zip(offsets.map { |offset| offset - middle })
            end

            # @param row [Array<String>]
            # @param wanted [Array<Float>] where each key of the row would like to be
            # @return [Hash{String => Float}] the places nearest to those that keep the order and the room
            def fit(row, wanted)
              offsets = packed(row)
              fitted = Isotonic.fit(shift(wanted, offsets, -1), row.map { |key| weight(key) })
              row.zip(shift(fitted, offsets, 1)).to_h
            end

            # @return [Array<Float>] each value with its offset added (+sign+ 1) or taken away (-1)
            def shift(values, offsets, sign) = values.zip(offsets).map { |value, offset| value + (sign * offset) }

            # @param values [Array<Float>]
            # @return [Float, nil] their mean, nil for none
            def mean(values) = values.empty? ? nil : values.sum / values.size

            # @return [Float] how far the key that moved most went
            def distance(before, after) = after.map { |key, value| (value - before.fetch(key)).abs }.max

            # @param place [Hash{String => Float}]
            # @return [Hash{String => Float}] the same places, the leftmost at 0
            def from_left(place)
              left = place.values.min
              place.transform_values { |value| (value - left).round(3) }
            end
          end

          # The place of each key along its row.
          class Positioning
            MAX_PASSES = 80
            STILL = 0.0005

            # @param rows [Array<Array<String>>] the keys of each row, in order
            # @param segments [PortalOrdering::Segments]
            def initialize(rows, segments)
              @rows = rows
              @segments = segments
              @place = Room.start(rows)
            end

            # Passes over the rows, down and up in turn, until no key moves.
            #
            # @return [Hash{String => Float}] the place of each key, the leftmost at 0
            def call
              MAX_PASSES.times.find { |pass| moved(pass.even? ? @rows : @rows.reverse) < STILL }
              Room.from_left(@place)
            end

            private

            def moved(rows)
              before = @place.dup
              rows.each { |row| settle(row) }
              Room.distance(before, @place)
            end

            def settle(row) = @place.merge!(Room.fit(row, row.map { |key| wanted(key) }))

            def wanted(key)
              Room.mean(@segments.neighbours(key).map { |other| @place.fetch(other) }) || @place.fetch(key)
            end
          end
        end
      end
    end
  end
end
