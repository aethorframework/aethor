# frozen_string_literal: true

require_relative "kit"

module Aethor
  module Support
    # Prepares the TTY before subprocesses that read passwords from the terminal.
    module InteractiveConsole
      FRAME = ("-" * 60).freeze

      module_function

      # Pauses active spinners, optionally prints guidance, runs the block, then
      # resumes spinners.
      #
      # @param preamble [String, nil] user-facing text shown before the subprocess
      # @yield subprocess work that needs an interactive TTY
      # @return [Object] block result
      def around(preamble: nil)
        AethorKit::Spinner::Registry.pause_all
        emit_preamble(preamble)
        yield
      ensure
        AethorKit::Spinner::Registry.resume_all
      end

      # @param preamble [String, nil]
      # @return [void]
      def emit_preamble(preamble)
        text = preamble.to_s.strip
        return if text.empty? || !$stdout.tty?

        $stdout.puts("", FRAME, text, FRAME, "")
        $stdout.flush
      end
    end
  end
end
