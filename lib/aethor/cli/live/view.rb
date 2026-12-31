# frozen_string_literal: true

require "i18n"
require "io/console"
require_relative "../../support/kit"
require_relative "screen"

module Aethor
  module Cli
    module Live
      # A command that follows what it shows until Ctrl+C: it renders a frame every +interval+ seconds and draws it in
      # place ({Screen}) with a footer that says the view is live, how to leave it and when it was read. A resize of
      # the terminal draws the last frame again at once, even while the next one is being read. The terminal does not
      # echo the keys pressed meanwhile, which would move the cursor off the frame. Ctrl+C shows the cursor again and
      # leaves the last frame.
      class View
        INTERVAL = 2
        SCOPE = "cli.live.view"
        # How often the wait between two frames looks for a resize.
        STEP = 0.1

        # What the view waits with and tells the time by.
        Timing = Data.define(:interval, :clock, :sleeper) do
          # @param interval [Numeric] seconds between two frames
          # @param clock [#call] the time now
          # @param sleeper [#call] sleeps the seconds it is given
          def initialize(interval: INTERVAL, clock: -> { Time.now }, sleeper: ->(seconds) { sleep(seconds) })
            super
          end

          # Sleeps until the next frame, or until Ctrl+C is pressed.
          #
          # @param signals [Signals]
          # @return [void]
          def wait(signals)
            (interval / STEP).round.times do
              break if signals.stopped?

              sleeper.call(STEP)
            end
          end
        end

        # The keyboard of the terminal: a key pressed while the view draws would echo and move the cursor off the frame.
        Keyboard = Data.define(:input) do
          # Runs the block with the echo off when the keyboard is a terminal, and drops what was typed meanwhile.
          #
          # @yield
          # @return [void]
          def quiet(&)
            return yield unless input.tty?

            begin
              input.noecho(&)
            ensure
              input.iflush
            end
          end
        end

        # @param render [#call] gives the next frame, as text
        # @param out [IO] the terminal
        # @param input [IO] the keyboard
        # @param timing [Timing]
        def initialize(render, out: $stdout, input: $stdin, timing: Timing.new)
          @render = render
          @timing = timing
          @screen = Screen.new(out)
          @keyboard = Keyboard.new(input)
        end

        # Draws frames until Ctrl+C.
        #
        # @return [void]
        def run
          screen = @screen
          @keyboard.quiet { screen.drawing { follow } }
        rescue Interrupt
          nil
        end

        # The signals a live view listens to while it draws: Ctrl+C (+INT+) stops it once the frame being read is done,
        # so no command it runs is cut off in the middle, and a resize (+WINCH+) calls +on_resize+ at once, while the
        # frame is read too.
        class Signals
          # @param on_resize [#call]
          def initialize(on_resize:)
            @on_resize = on_resize
            @stopped = false
          end

          # Listens while the block runs, then puts back what handled the signals before.
          #
          # @yield
          # @return [void]
          def listening
            previous = {
              "INT" => Signal.trap("INT") { @stopped = true },
              "WINCH" => Signal.trap("WINCH") { @on_resize.call },
            }
            yield
          ensure
            previous&.each { |signal, handler| Signal.trap(signal, handler || "DEFAULT") }
          end

          # Runs the block again and again, listening, until Ctrl+C is pressed.
          #
          # @yield
          # @return [void]
          def follow
            listening { yield until stopped? }
          end

          # @return [Boolean] whether Ctrl+C was pressed
          def stopped? = @stopped
        end

        private

        def follow
          signals = Signals.new(on_resize: @screen.method(:repaint))
          signals.follow { tick(signals) }
        end

        def tick(signals)
          @screen.show(@render.call, footer)
          @timing.wait(signals)
        end

        def footer
          AethorKit::Style.paint(I18n.t("#{SCOPE}.footer", time: @timing.clock.call.strftime("%H:%M:%S")), :muted)
        end
      end
    end
  end
end
