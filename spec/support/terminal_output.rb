# frozen_string_literal: true

require "stringio"

# A StringIO that answers +tty?+ as told, to test output that depends on a terminal.
class TerminalOutput < StringIO
  # @param tty [Boolean]
  def initialize(tty:)
    super(+"")
    @tty = tty
  end

  # @return [Boolean]
  def tty? = @tty
end
