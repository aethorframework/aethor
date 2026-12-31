# frozen_string_literal: true

require_relative "../../support/kit"

module Aethor
  module Cli
    module Live
      # Draws the frames of a live view in place on the normal screen: the cursor goes back to the top of the last
      # frame, each line is written over the old one and cleared to its end, and what is left below is cleared. A frame
      # whose body did not change rewrites only its footer. The scrollback and the last frame stay.
      #
      # The way back counts the rows the terminal used, not the lines: a line wider than the terminal takes more than
      # one. After a resize the terminal may have wrapped the last frame again, so the next one clears the screen and
      # is drawn from its top.
      class Screen
        ESCAPES = /\e\[[0-9;?]*[A-Za-z]/

        # The control sequences that clear what was drawn.
        module Clear
          BELOW = "\e[J"
          LINE = "\e[K"
          # Moves the cursor to the top left of the screen and clears it.
          SCREEN = "\e[H\e[2J"
        end

        # The control sequences that move or hide the cursor.
        module Cursor
          HIDE = "\e[?25l"
          SHOW = "\e[?25h"
          # Moves the cursor to the start of the line +n+ lines up.
          UP = "\e[%dF"
        end

        # What is on the screen: the body of the last frame, the rows it took, and whether the next frame clears the
        # screen first.
        Drawn = Data.define(:body, :height, :cleared)

        # @param out [IO] the terminal
        # @param columns [#call] the columns of the terminal now, nil when it does not say
        def initialize(out, columns: -> { AethorKit::Logo::Capabilities.columns(out) })
          @out = out
          @columns = columns
          @drawn = Drawn.new(body: nil, height: 0, cleared: false)
        end

        # @param body [String] the frame, without its footer
        # @param footer [String] the line under it
        # @return [void]
        def show(body, footer)
          body == @drawn.body ? rewrite_footer(footer) : redraw(body, footer)
          @out.flush
        end

        # Hides the cursor while the block draws, and shows it again however it ends.
        #
        # @yield
        # @return [void]
        def drawing
          @out.write(Cursor::HIDE)
          yield
        ensure
          @out.write(Cursor::SHOW)
          @out.flush
        end

        # Draws the next frame whole, on a cleared screen: the terminal was resized, so the last frame may take other
        # rows now.
        #
        # @return [void]
        def invalidate
          @drawn = @drawn.with(body: nil, cleared: true)
        end

        private

        def redraw(body, footer)
          lines = [*body.lines(chomp: true), "", footer]
          @out.write("#{rewind}#{lines.map { |line| "#{line}#{Clear::LINE}\n" }.join}#{Clear::BELOW}")
          @drawn = Drawn.new(body:, height: Rows.new(@columns.call).of(lines), cleared: false)
        end

        # @return [String] what takes the cursor back to the top of the last frame: nothing before the first, the top
        #   of a cleared screen after a resize
        def rewind
          drawn = @drawn
          return Clear::SCREEN if drawn.cleared

          height = drawn.height
          height.positive? ? format(Cursor::UP, height) : ""
        end

        def rewrite_footer(footer)
          @out.write("#{format(Cursor::UP, 1)}#{footer}#{Clear::LINE}\n")
        end

        # The rows of the terminal some lines take, each at least one, a wider one as many as it wraps onto.
        Rows = Data.define(:columns) do
          # @param lines [Array<String>]
          # @return [Integer]
          def of(lines) = lines.sum { |line| rows(line.gsub(ESCAPES, "").size) }

          private

          def rows(width)
            return 1 unless columns&.positive? && width.positive?

            ((width - 1) / columns) + 1
          end
        end
        private_constant :Rows
      end
    end
  end
end
