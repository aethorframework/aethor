# frozen_string_literal: true

require "i18n"
require_relative "../../support/kit"
require_relative "screen"

module Aethor
  module Cli
    module Live
      # A command that follows what it shows until Ctrl+C: it renders a frame every +interval+ seconds and draws it in
      # place ({Screen}) with a footer that says the view is live, how to leave it and when it was read. A resize of
      # the terminal draws the next frame at once and whole. Ctrl+C shows the cursor again and leaves the last frame.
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
        end

        # @param render [#call] gives the next frame, as text
        # @param out [IO] the terminal
        # @param timing [Timing]
        def initialize(render, out: $stdout, timing: Timing.new)
          @render = render
          @timing = timing
          @screen = Screen.new(out)
          @signals = Signals.new
        end

        # Draws frames until Ctrl+C.
        #
        # @return [void]
        def run
          signals = @signals
          @screen.drawing { signals.listening { tick until signals.stopped? } }
        rescue Interrupt
          nil
        end

        # The signals a live view listens to while it draws: Ctrl+C (+INT+) stops it once the frame being read is done,
        # so no command it runs is cut off in the middle, and a resize (+WINCH+) draws the next frame at once.
        class Signals
          def initialize
            @stopped = false
            @resized = false
          end

          # Listens while the block runs, then puts back what handled the signals before.
          #
          # @yield
          # @return [void]
          def listening
            previous = {
              "INT" => Signal.trap("INT") { @stopped = true },
              "WINCH" => Signal.trap("WINCH") { @resized = true },
            }
            yield
          ensure
            previous&.each { |signal, handler| Signal.trap(signal, handler || "DEFAULT") }
          end

          # @return [Boolean] whether Ctrl+C was pressed
          def stopped? = @stopped

          # @return [Boolean] whether the terminal was resized since the last time it was asked; asking clears it
          def take_resize
            resized = @resized
            @resized = false
            resized
          end

          # @return [Boolean] whether the wait for the next frame ends now
          def interrupted? = @stopped || @resized
        end

        private

        def tick
          @screen.invalidate if @signals.take_resize
          @screen.show(@render.call, footer)
          wait
        end

        # Sleeps until the next frame, or until the terminal is resized or Ctrl+C is pressed.
        def wait
          timing = @timing
          (timing.interval / STEP).round.times do
            break if @signals.interrupted?

            timing.sleeper.call(STEP)
          end
        end

        def footer
          AethorKit::Style.paint(I18n.t("#{SCOPE}.footer", time: @timing.clock.call.strftime("%H:%M:%S")), :muted)
        end
      end
    end
  end
end
