# frozen_string_literal: true

# A Thor shell stand-in that keeps what it is told to print, laid out as Thor::Shell::Basic does
# (+say_status+ right-aligns the label in 12 columns), without colors.
class RecordingShell
  # @return [Array<String>]
  attr_reader :lines

  def initialize
    @lines = []
  end

  # @return [IO] a stream that is not a terminal, so a report writer does not wrap to a terminal width
  def stdout
    @stdout ||= StringIO.new
  end

  # @param text [String]
  # @return [void]
  def say(text = "")
    @lines << text.to_s.chomp
  end

  # @param label [Symbol, String]
  # @param text [String]
  # @param _color [Symbol]
  # @return [void]
  def say_status(label, text, _color = nil)
    @lines << "#{label.to_s.rjust(12)}  #{text}"
  end

  # @param text [String]
  # @return [String]
  def set_color(text, *)
    text
  end

  # @return [String] every line, joined
  def output
    @lines.join("\n")
  end
end
