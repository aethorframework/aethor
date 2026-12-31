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
          @resized = false
        end

        # Draws frames until Ctrl+C.
        #
        # @return [void]
        def run
          @screen.drawing { on_resize { loop { tick } } }
        rescue Interrupt
          nil
        end

        private

        # Notes a resize of the terminal while the block runs, then puts back what handled it before.
        def on_resize
          previous = Signal.trap("WINCH") { @resized = true }
          yield
        ensure
          Signal.trap("WINCH", previous || "DEFAULT")
        end

        def tick
          if @resized
            @resized = false
            @screen.invalidate
          end
          @screen.show(@render.call, footer)
          wait
        end

        # Sleeps until the next frame, or until the terminal is resized.
        def wait
          timing = @timing
          (timing.interval / STEP).round.times do
            break if @resized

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
