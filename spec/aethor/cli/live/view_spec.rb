# frozen_string_literal: true

require "stringio"
require "aethor/cli/live/view"

RSpec.describe Aethor::Cli::Live::View do
  subject(:view) { described_class.new(render, out:, timing:) }

  let(:out) { StringIO.new }
  let(:frames) { ["A\n", "B\n"] }
  let(:naps) { [] }
  # Ctrl+C once the second frame has been drawn: two waits of 20 naps of 0.1 s.
  let(:sleeper) { ->(seconds) { (naps << seconds).size > 20 ? raise(Interrupt) : nil } }
  let(:timing) { described_class::Timing.new(clock: -> { Time.utc(2026, 12, 31, 7, 42, 10) }, sleeper:) }

  def render = -> { frames.shift || frames_after }

  def frames_after = "B\n"

  describe "#run" do
    before do
      view.run
    end

    it "draws a frame every two seconds" do
      expect(out.string.scan(/[AB]\e\[K/).size).to eq(2)
    end

    it "waits in steps of a tenth of a second" do
      expect(naps.uniq).to eq([0.1])
    end

    it "says under each frame that it is live, how to leave and when it was read" do
      expect(out.string).to include("live · Ctrl+C · 07:42:10")
    end

    it "hides the cursor while it draws" do
      expect(out.string).to start_with("\e[?25l")
    end

    it "shows the cursor again on Ctrl+C" do
      expect(out.string).to end_with("\e[?25h")
    end
  end

  context "when the terminal is resized" do
    let(:frames) { Array.new(5, "A\n") }

    let(:sleeper) do
      lambda do |_seconds|
        naps << :nap
        Process.kill("WINCH", Process.pid) if naps.size == 1
        raise Interrupt if naps.size > 3
      end
    end

    it "draws the next frame at once and whole" do
      view.run
      expect(out.string.scan(/A\e\[K/).size).to eq(2)
    end
  end

  context "when Ctrl+C is pressed while a frame is read" do
    let(:frames) { Array.new(5, "A\n") }
    let(:sleeper) { ->(_seconds) { naps << :nap } }

    def render
      lambda do
        Process.kill("INT", Process.pid) if naps.empty?
        frames.shift
      end
    end

    it "lets the frame finish and stops before the next" do
      view.run
      expect(out.string.scan(/A\e\[K/).size).to eq(1)
    end

    it "does not wait for the next frame" do
      view.run
      expect(naps).to eq([])
    end

    it "puts back what handled Ctrl+C before" do
      handler = Signal.trap("INT", "DEFAULT")
      view.run
      expect(Signal.trap("INT", handler)).to eq("DEFAULT")
    end
  end
end
