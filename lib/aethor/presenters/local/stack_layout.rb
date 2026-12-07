# frozen_string_literal: true

require_relative "stack_grid"

module Aethor
  module Presenters
    module Local
      # Makes the status table fit the width of the terminal. The last column (the ports) is the one that
      # grows, so it wraps inside its own column when it does not fit; when it would be left too narrow to
      # wrap, the columns that matter least go, one at a time, until it has room. Nothing is cut.
      class StackLayout
        GAP = 3
        # The narrowest the last column is allowed to be before another column goes.
        MIN_LAST = 16
        # The columns that go first when the table does not fit.
        DROP_ORDER = %w[COMMAND CREATED NAME IMAGE].freeze
        SEPARATOR = ", "

        # Packs the items of the last column into lines no longer than +room+; every line but the last ends
        # in the comma that separates it from the next. Made for one use.
        class Wrapper
          def initialize(room)
            @room = room
            @rows = []
          end

          # @param items [Array<String>]
          # @return [Array<String>]
          def lines(items)
            items.each { |item| add(item) }
            @rows.each_with_index.map { |line, at| at < @rows.size - 1 ? "#{line}," : line }
          end

          private

          def add(item)
            last = @rows.last
            last && last.size + SEPARATOR.size + item.size <= @room ? last << SEPARATOR << item : @rows << +item
          end
        end

        # @return [StackGrid] the grid with the columns that fit
        attr_reader :grid

        # @param grid [StackGrid]
        # @param width [Integer, nil] columns of the terminal; nil when it does not say (nothing is fitted)
        def initialize(grid, width)
          @width = width
          @grid = grid
          fit if width
        end

        # @param text [String] the cell of the last column
        # @return [Array<String>] the lines of +text+ that fit the room of the last column, split between items
        def last_lines(text)
          items = text.split(SEPARATOR)
          return [text] unless @width && items.any?

          Wrapper.new(room).lines(items)
        end

        private

        def fit
          DROP_ORDER.each { |title| @grid = @grid.without(title) if squeezed?(title) }
        end

        def squeezed?(title)
          @grid.titles.include?(title) && room < MIN_LAST
        end

        def room
          @grid.room(@width, GAP)
        end
      end
    end
  end
end
