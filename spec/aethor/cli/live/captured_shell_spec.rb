# frozen_string_literal: true

require "aethor/cli/live/captured_shell"

RSpec.describe Aethor::Cli::Live::CapturedShell do
  subject(:shell) { described_class.new(colors:) }

  let(:colors) { false }

  describe "#text" do
    it "is what was said" do
      shell.say("hello")
      expect(shell.text).to eq("hello\n")
    end
  end

  describe "#set_color" do
    it "leaves the text plain when the terminal shows no colors" do
      expect(shell.set_color("ok", :red)).to eq("ok")
    end

    context "when the terminal shows colors" do
      let(:colors) { true }

      it "colors the text" do
        expect(shell.set_color("ok", :red)).to start_with("\e[")
      end
    end
  end
end
