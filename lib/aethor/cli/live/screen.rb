# frozen_string_literal: true

module Aethor
  module Cli
    module Live
      # Draws the frames of a live view in place on the normal screen: the cursor goes back to the top of the last
      # frame, each line is written over the old one and cleared to its end, and what is left below is cleared. A frame
      # whose body did not change rewrites only its footer. The scrollback and the last frame stay.
      class Screen
        # Moves the cursor to the start of the line +n+ lines up.
        CLEAR_BELOW = "\e[J"
        CLEAR_LINE = "\e[K"
        HIDE_CURSOR = "\e[?25l"
        SHOW_CURSOR = "\e[?25h"
        UP = "\e[%dF"

        # @param out [IO] the terminal
        def initialize(out)
          @out = out
          @body = nil
          @height = 0
        end

        # @param body [String] the frame, without its footer
        # @param footer [String] the line under it
        # @return [void]
        def show(body, footer)
          body == @body ? rewrite_footer(footer) : redraw(body, footer)
          @out.flush
        end

        # Hides the cursor while the block draws, and shows it again however it ends.
        #
        # @yield
        # @return [void]
        def drawing
          @out.write(HIDE_CURSOR)
          yield
        ensure
          @out.write(SHOW_CURSOR)
          @out.flush
        end

        # Draws the next frame whole, as after the terminal was resized.
        #
        # @return [void]
        def invalidate
          @body = nil
        end

        private

        def redraw(body, footer)
          lines = [*body.lines(chomp: true), "", footer]
          @out.write("#{rewind}#{lines.map { |line| "#{line}#{CLEAR_LINE}\n" }.join}#{CLEAR_BELOW}")
          @body = body
          @height = lines.size
        end

        # @return [String] what takes the cursor back to the top of the last frame; nothing before the first
        def rewind = @height.positive? ? format(UP, @height) : ""

        def rewrite_footer(footer)
          @out.write("#{format(UP, 1)}#{footer}#{CLEAR_LINE}\n")
        end
      end
    end
  end
end
