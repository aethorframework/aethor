# frozen_string_literal: true

require "json"
require_relative "paint"
require_relative "stack_container"
require_relative "stack_layout"

module Aethor
  module Presenters
    module Local
      # The status table of the stack, built from +compose ps --format json+: a few columns that say what a
      # reader wants to know (service, state, image, ports), or every column with +-v+. The ports read
      # +5433→5432+ and +3000+, not the runtime's +0.0.0.0:5433->5432/tcp, [::]:5433->5432/tcp+. The table fits
      # the width of the terminal ({StackLayout}) and is painted with the palette: titles in the violet of
      # the brand, names in Ice, the rest in Fog, and the state in mint, amber or coral.
      class StackServices
        BRIEF = %w[SERVICE STATUS IMAGE PORTS].freeze
        FULL = %w[NAME SERVICE IMAGE COMMAND CREATED STATUS PORTS].freeze
        SEPARATOR = " " * StackLayout::GAP

        # How the table is shown: the shell that colors it, the columns of the terminal (nil when it does not
        # say) and the titles of the columns to show ({BRIEF} or {FULL}).
        View = Data.define(:shell, :width, :titles)

        class << self
          # @param output [String] what +compose ps --format json+ printed
          # @param view [View]
          # @return [String, nil] the table (empty without containers), or nil when +output+ is not their JSON
          def render(output, view)
            containers = parse(output)
            containers && (containers.empty? ? "" : new(containers, view).render)
          end

          # @param outcome [Array(Symbol, String), Symbol] what the stack's status gave: +[:ok, output]+, +:missing+
          #   (nothing rendered yet) or why it gave nothing
          # @return [Array<StackContainer>, nil] its containers; none while nothing is rendered; nil when it has no
          #   JSON of them
          def containers_of(outcome)
            return [] if outcome == :missing

            parse(outcome.last) if outcome.is_a?(Array)
          end

          # @return [Array<StackContainer>, nil] the containers of +output+; nil when it is not their JSON
          def parse(output)
            documents(output.to_s.strip).map { |data| StackContainer.from_json(data) }
          rescue JSON::ParserError, NoMethodError, TypeError
            nil
          end

          private

          # compose prints an array, or one JSON document per line from version 2.21.
          def documents(text)
            text.start_with?("[") ? JSON.parse(text) : text.lines.map { |line| JSON.parse(line) }
          end
        end

        def initialize(containers, view)
          @containers = containers
          @paint = Paint.new(view.shell)
          titles = view.titles
          rows = containers.map { |container| container.cells(titles) }
          @layout = StackLayout.new(StackGrid.new(titles:, rows:), view.width)
        end

        # @return [String]
        def render
          body = @containers.zip(@layout.grid.rows).flat_map { |container, cells| rows(container, cells) }
          [header, *body].join("\n")
        end

        private

        def header
          titles = @layout.grid.titles
          paint(titles, Array.new(titles.size, :accent), :bold)
        end

        # The line of a container, and the lines its ports wrap onto under their column.
        def rows(container, cells)
          roles = container.roles(@layout.grid.titles)
          first, *more = @layout.last_lines(cells.last)
          leading = cells[0...-1]
          [paint([*leading, first], roles), *more.map { |text| paint([*Array.new(leading.size, ""), text], roles) }]
        end

        # The cells padded to their column and painted; nothing trails the line.
        def paint(cells, roles, *styles)
          cells.zip(@layout.grid.widths, roles).map do |cell, width, role|
            @paint.call(cell.ljust(width), role, *styles)
          end.join(SEPARATOR).rstrip
        end
      end
    end
  end
end
