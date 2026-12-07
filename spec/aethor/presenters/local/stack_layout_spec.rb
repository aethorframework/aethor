# frozen_string_literal: true

require "aethor/presenters/local/stack_layout"

RSpec.describe Aethor::Presenters::Local::StackLayout do
  subject(:layout) { described_class.new(grid, width) }

  let(:width) { 40 }

  let(:grid) do
    Aethor::Presenters::Local::StackGrid.new(
      titles: %w[SERVICE IMAGE PORTS],
      rows: [["cart", "sample-cart", "80→80, 443→443, 5433→5432"]],
    )
  end

  it "keeps every column when the table fits" do
    expect(described_class.new(grid, 100).grid.titles).to eq(%w[SERVICE IMAGE PORTS])
  end

  it "wraps the last column between its ports, a comma ending each line but the last" do
    expect(layout.last_lines("80→80, 443→443, 5433→5432")).to eq(["80→80, 443→443,", "5433→5432"])
  end

  it "does not wrap without the width of the terminal" do
    expect(described_class.new(grid, nil).last_lines("80→80, 443→443")).to eq(["80→80, 443→443"])
  end

  it "keeps an empty cell as it is" do
    expect(layout.last_lines("")).to eq([""])
  end

  context "when the last column would be left too narrow" do
    let(:width) { 30 }

    it "drops the columns that matter least" do
      expect(layout.grid.titles).to eq(%w[SERVICE PORTS])
    end
  end
end
