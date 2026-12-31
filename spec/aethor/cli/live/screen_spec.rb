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

  describe "#invalidate" do
    before do
      screen.show("A\n", "live")
      screen.invalidate
      out.truncate(0)
      out.rewind
    end

    it "draws the next frame whole, even when it did not change" do
      screen.show("A\n", "live")
      expect(out.string).to eq("\e[3FA\e[K\n\e[K\nlive\e[K\n\e[J")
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
