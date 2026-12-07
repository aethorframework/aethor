# frozen_string_literal: true

require_relative "paint"

module Aethor
  module Presenters
    module Local
      # Colors the table of +compose ps+ with the palette of the CLI: the header in the violet of the brand,
      # the names of the container and the service in Ice, what is secondary (image, command, age, ports) in
      # Fog, and the state in the color of its status word (mint, amber, coral). Text that is not a table
      # is returned as it came.
      class StackTable
        HEADER = /\ANAME\b/
        COLUMN = /\S+/
        ROLES = {
          "NAME" => :strong,
          "SERVICE" => :strong,
        }.freeze
        STATES = [
          [/unhealthy|exit|dead|restarting/i, :error],
          [/starting|created|paused/i, :warning],
          [/\bup\b/i, :ok],
        ].freeze

        class << self
          # @param output [String] what +compose ps+ printed
          # @param shell [Thor::Shell] colors the text, or leaves it plain when the output shows no color
          # @return [String] the table, colored
          def paint(output, shell:)
            new(output, shell:).paint
          end

          # @param title [String] the title of a column
          # @param text [String] a cell of that column
          # @return [Symbol, nil] the role of the palette that colors the cell
          def role_for(title, text)
            return STATES.find { |pattern, _role| pattern.match?(text) }&.last if title == "STATUS"

            ROLES.fetch(title, :muted)
          end
        end

        def initialize(output, shell:)
          @lines = output.to_s.lines.map(&:chomp)
          @paint = Paint.new(shell)
        end

        # @return [String]
        def paint
          return @lines.join("\n") unless table?

          [paint_header, *@lines.drop(1).map { |line| paint_row(line) }].join("\n")
        end

        private

        def table?
          @lines.first&.match?(HEADER)
        end

        def titles
          @titles ||= @lines.first.scan(COLUMN)
        end

        # @return [Array<Integer>] where each column of the header starts
        def starts
          @starts ||= @lines.first.enum_for(:scan, COLUMN).map { Regexp.last_match.begin(0) }
        end

        def paint_header
          titles.each_index.map { |index| @paint.call(cell(@lines.first, index), :accent, :bold) }.join
        end

        def paint_row(line)
          return line if line.strip.empty? || line.size < starts.last

          titles.each_index.map { |index| paint_cell(line, index) }.join
        end

        def paint_cell(line, index)
          text = cell(line, index)
          role = self.class.role_for(titles.fetch(index), text)
          role ? @paint.call(text, role) : text
        end

        # The text of a column, with the padding that keeps the next column where it was.
        def cell(line, index)
          from = starts.fetch(index)
          index == titles.size - 1 ? line[from..].to_s : line[from...starts.fetch(index + 1)].to_s
        end
      end
    end
  end
end
