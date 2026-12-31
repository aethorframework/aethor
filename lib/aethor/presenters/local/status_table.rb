# frozen_string_literal: true

require "i18n"
require_relative "paint"
require_relative "stack_grid"
require_relative "stack_layout"
require_relative "status_row"

module Aethor
  module Presenters
    module Local
      # The tables of a frame of +aethor status+, laid out on one grid so the host's and the workspace's line up: the
      # title of the table over its first column, a led and a name on each row, the status in the color of the led and
      # the rest in Fog. The grid fits the terminal as the table of the stack does ({StackLayout}).
      class StatusTable
        SCOPE = "presenters.local.status_frame.sections"
        SEPARATOR = " " * StackLayout::GAP

        # @param rows [Array<StatusRow>] every row of every table, which sizes the columns
        # @param titles [Array<String>] the columns after the first
        # @param view [#shell, #width]
        def initialize(rows, titles, view)
          @shell = view.shell
          @paint = Paint.new(@shell)
          first = I18n.t(SCOPE).values.max_by(&:size)
          grid = StackGrid.new(titles: [first, *titles], rows: rows.map { |row| row.grid_cells(titles) })
          @layout = StackLayout.new(grid, view.width)
        end

        # @param scope [Symbol] +:host+ or +:workspace+
        # @param rows [Array<StatusRow>]
        # @return [Array<String>] the title line and the lines of the rows
        def lines(scope, rows)
          [heading(scope), *rows.flat_map { |row| row_lines(row) }]
        end

        private

        def titles = @layout.grid.titles.drop(1)

        def widths = @layout.grid.widths

        def heading(scope)
          cells = [I18n.t("#{SCOPE}.#{scope}"), *titles]
          RowPainter.joined(cells.zip(widths).map { |cell, width| @shell.set_color(cell.ljust(width), :bold) })
        end

        # The line of a row, and the lines its last cell wraps onto under its column.
        def row_lines(row)
          *leading, last = row.values(titles)
          first, *more = @layout.last_lines(last)
          painter = RowPainter.new(row, titles, widths, @paint)
          [painter.first_line([*leading, first]), *more.map { |text| painter.continued(leading.size, text) }]
        end

        # Paints the lines of one row: its led and its name first, its status in the color of the led, the rest in
        # Fog, each cell padded to its column.
        class RowPainter
          class << self
            # @param cells [Array<String>]
            # @return [String] the cells joined by the gap, nothing trailing
            def joined(cells) = cells.join(SEPARATOR).rstrip
          end

          # @param row [StatusRow]
          # @param titles [Array<String>] the columns after the first
          # @param widths [Array<Integer>] the width of every column, the first included
          # @param paint [Paint]
          def initialize(row, titles, widths, paint)
            @row = row
            @first, *rest = widths
            @columns = titles.map { |title| title == "STATUS" ? row.role : :muted }.zip(rest)
            @paint = paint
          end

          # @param cells [Array<String>] the cells after the first
          # @return [String] the row's line: its led and name, then its cells
          def first_line(cells) = self.class.joined([lead, *painted(cells)])

          # @param blanks [Integer] the cells left blank before the last
          # @param text [String] the part of the last cell that wrapped onto this line
          # @return [String]
          def continued(blanks, text)
            self.class.joined([" " * @first, *painted([*Array.new(blanks, ""), text])])
          end

          private

          def lead
            led, name = @row.label.split(" ", 2)
            "#{@paint.call(led, @row.role)} #{@paint.call(name.ljust(@first - led.size - 1), :strong)}"
          end

          def painted(cells)
            cells.zip(@columns).map { |cell, (role, width)| @paint.call(cell.ljust(width), role) }
          end
        end
      end
    end
  end
end
