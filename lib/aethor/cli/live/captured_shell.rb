# frozen_string_literal: true

require "stringio"
require_relative "../../support/kit"

module Aethor
  module Cli
    module Live
      # The shell a frame of a live view is printed into: the shell of every command ({AethorKit::Cli::Shell}),
      # writing to a buffer instead of the terminal, with colors when the terminal shows them.
      class CapturedShell < AethorKit::Cli::Shell
        # @param colors [Boolean] whether the terminal the frame is drawn on shows colors
        def initialize(colors:)
          super()
          @colors = colors
          @buffer = StringIO.new
        end

        # @return [StringIO] the buffer the frame is written to
        def stdout = @buffer

        # @return [String] what was printed
        def text = @buffer.string

        private

        def can_display_colors? = @colors
      end
    end
  end
end
