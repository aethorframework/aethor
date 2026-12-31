# frozen_string_literal: true

require "stringio"
require "aethor/cli/live/screen"

RSpec.describe Aethor::Cli::Live::Screen do
  subject(:screen) { described_class.new(out) }

  let(:out) { StringIO.new }

  describe "#show" do
    it "writes the frame, a blank line and the footer, each cleared to its end" do
      screen.show("A\nB\n", "live")
      expect(out.string).to eq("A\e[K\nB\e[K\n\e[K\nlive\e[K\n\e[J")
    end

    context "with a frame drawn before" do
      before do
        screen.show("A\nB\n", "live")
        out.truncate(0)
        out.rewind
      end

      it "goes back to the top of it to draw the next one" do
        screen.show("C\n", "live")
        expect(out.string).to start_with("\e[4FC\e[K\n")
      end

      it "clears what the shorter frame leaves below" do
        screen.show("C\n", "live")
        expect(out.string).to end_with("\e[J")
      end

      it "rewrites only the footer of a frame that did not change" do
        screen.show("A\nB\n", "later")
        expect(out.string).to eq("\e[1Flater\e[K\n")
      end
    end
  end

  describe "#repaint" do
    context "with a frame drawn before" do
      before do
        screen.show("A\n", "live")
        screen.show("A\n", "later")
        out.truncate(0)
        out.rewind
      end

      it "draws it again at once, with its last footer, on a cleared screen" do
        screen.repaint
        expect(out.string).to eq("\e[H\e[2JA\e[K\n\e[K\nlater\e[K\n\e[J")
      end

      it "leaves a next frame that did not change to rewrite only its footer" do
        screen.repaint
        out.truncate(0)
        out.rewind
        screen.show("A\n", "live")
        expect(out.string).to eq("\e[1Flive\e[K\n")
      end

      it "goes back to counting rows after it" do
        screen.repaint
        screen.show("B\n", "live")
        expect(out.string).to include("\e[3FB")
      end
    end

    context "without a frame drawn before" do
      before do
        screen.repaint
      end

      it "writes nothing" do
        expect(out.string).to eq("")
      end

      it "has the first frame clear the screen" do
        screen.show("A\n", "live")
        expect(out.string).to start_with("\e[H\e[2JA")
      end
    end

    context "when it is asked while a frame is written" do
      before do
        allow(out).to receive(:write).and_wrap_original do |write, text|
          screen.repaint if text.start_with?("A")
          write.call(text)
        end
        screen.show("A\n", "live")
      end

      it "draws the frame again once that write ends" do
        expect(out.string).to eq("A\e[K\n\e[K\nlive\e[K\n\e[J\e[H\e[2JA\e[K\n\e[K\nlive\e[K\n\e[J")
      end
    end
  end

  context "with a terminal narrower than a line" do
    subject(:screen) { described_class.new(out, columns: -> { 4 }) }

    before do
      screen.show("ABCDEFGHIJ\n", "live")
      out.truncate(0)
      out.rewind
    end

    it "goes back over every row the line wrapped onto" do
      screen.show("A\n", "live")
      expect(out.string).to start_with("\e[5FA")
    end

    it "counts a line by what it shows, not by its colors" do
      screen.show("\e[31mAB\e[0m\n", "live")
      out.truncate(0)
      out.rewind
      screen.show("C\n", "live")
      expect(out.string).to start_with("\e[3FC")
    end
  end

  describe "#drawing" do
    it "hides the cursor while it draws" do
      screen.drawing { out.write("frame") }
      expect(out.string).to eq("\e[?25lframe\e[?25h")
    end

    it "shows it again when the drawing is interrupted" do
      expect { screen.drawing { raise Interrupt } }
        .to raise_error(Interrupt)
        .and change(out, :string).to(end_with("\e[?25h"))
    end
  end
end
