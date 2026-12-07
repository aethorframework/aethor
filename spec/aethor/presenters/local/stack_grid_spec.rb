# frozen_string_literal: true

require "aethor/presenters/local/stack_grid"

RSpec.describe Aethor::Presenters::Local::StackGrid do
  subject(:grid) do
    described_class.new(titles: %w[SERVICE STATUS PORTS], rows: [%w[cart Up 3000], %w[traefik Exited 80→80]])
  end

  it "measures each column by its longest cell, title included" do
    expect(grid.widths).to eq([7, 6, 5])
  end

  it "drops a column with its cells" do
    expect(grid.without("STATUS"))
      .to have_attributes(titles: %w[SERVICE PORTS], rows: [%w[cart 3000], %w[traefik 80→80]])
  end

  it "tells the room the last column has left" do
    expect(grid.room(40, 3)).to eq(40 - 7 - 6 - 6)
  end
end
