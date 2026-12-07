# frozen_string_literal: true

require "aethor/presenters/local/paint"

RSpec.describe Aethor::Presenters::Local::Paint do
  subject(:paint) { described_class.new(shell) }

  let(:shell) { instance_double(Thor::Shell::Color) }

  before do
    allow(shell).to receive(:set_color) { |text, *codes| "<#{codes.join(",")}>#{text}</>" }
    AethorKit::Style.use_palette(AethorKit::Style::Palette.new(theme: :dark, truecolor: true))
  end

  after do
    AethorKit::Style.use_palette(nil)
  end

  it "paints the words and leaves the padding plain" do
    expect(paint.call("web   ", :ok)).to eq("<\e[38;2;79;209;165m>web</>   ")
  end

  it "passes the extra styles on" do
    expect(paint.call("web", :ok, :bold)).to eq("<\e[38;2;79;209;165m,bold>web</>")
  end

  it "leaves a blank cell as it is" do
    expect(paint.call("   ", :ok)).to eq("   ")
  end

  context "when the palette has no color for the role" do
    before do
      AethorKit::Style.use_palette(AethorKit::Style::Palette.new(theme: :light, truecolor: true))
    end

    it "leaves the text as it is" do
      expect(paint.call("web", :muted)).to eq("web")
    end
  end
end
