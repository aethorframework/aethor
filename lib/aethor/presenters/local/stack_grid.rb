# frozen_string_literal: true

module Aethor
  module Presenters
    module Local
      # The columns of the status table and the cells under them.
      StackGrid = Data.define(:titles, :rows) do
        # @return [Array<Integer>] the width of each column: its longest cell, title included
        def widths
          titles.zip(*rows).map { |column| column.map(&:size).max }
        end

        # @param title [String]
        # @return [StackGrid] the grid without the column +title+
        def without(title)
          kept = titles.zip(*rows).reject { |column| column.first == title }
          self.class.new(titles: kept.map(&:first), rows: kept.map { |column| column.drop(1) }.transpose)
        end

        # @param width [Integer] columns of the terminal
        # @param gap [Integer] columns between two columns of the table
        # @return [Integer] the columns the last column has left
        def room(width, gap)
          leading = widths.take(titles.size - 1)
          width - leading.sum - (gap * leading.size)
        end
      end
    end
  end
end
