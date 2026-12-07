# frozen_string_literal: true

require_relative "../../support/kit"

module Aethor
  module Presenters
    module Local
      # Paints the words of a table cell in the color of a role of the palette, leaving the padding around
      # them plain so the columns stay aligned.
      class Paint
        WORDS = /\S(?:.*\S)?/

        # @param shell [Thor::Shell] colors the text, or leaves it plain when the output shows no color
        def initialize(shell)
          @shell = shell
        end

        # @param text [String] a cell, with its padding
        # @param role [Symbol] a role of the {AethorKit::Style::Palette}
        # @param styles [Array<Symbol>] extra Thor styles, such as +:bold+
        # @return [String] +text+ with its words painted; +text+ as it is where the palette has no color for +role+
        def call(text, role, *styles)
          code = AethorKit::Style.escape(role)
          code ? text.sub(WORDS) { |words| @shell.set_color(words, code, *styles) } : text
        end
      end
    end
  end
end
