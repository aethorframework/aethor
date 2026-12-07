# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_ordering"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalOrdering do
  def ordering = Aethor::Pipeline::Rendering::WorkspaceApps::PortalOrdering

  # Two apps on the top row in the "wrong" order for the databases under them.
  let(:rank) { { "a" => 0, "b" => 0, "x" => 1, "y" => 1 } }
  let(:chains) { { 0 => %w[a y], 1 => %w[b x] } }

  describe described_class::Segments do
    subject(:segments) do
      described_class.new({ "a" => 0, "b" => 1, "c" => 1 }, { 0 => %w[a b], 1 => %w[c a], 2 => %w[b c] })
    end

    it "joins each card to what it links to on the row above and the row below" do
      expect([segments.below("a"), segments.above("b")]).to eq([%w[b c], %w[a]])
    end

    it "lists what a card joins on both sides" do
      expect(segments.neighbours("c")).to eq(%w[a])
    end

    it "leaves out a link along a row" do
      expect(segments.pairs).to eq([%w[a b], %w[a c]])
    end
  end

  describe described_class::Crossings do
    let(:pairs) { [%w[a y], %w[b x]] }

    it "counts two segments whose ends are in opposite orders as a crossing" do
      expect(described_class.count([%w[a b], %w[x y]], pairs)).to eq(1)
    end

    it "counts no crossing when the ends are in the same order" do
      expect(described_class.count([%w[a b], %w[y x]], pairs)).to eq(0)
    end
  end

  describe described_class::Ordering do
    let(:priority) { { "a" => 0, "b" => 1, "x" => 2, "y" => 3 } }

    it "orders a row under the cards it links to, so that no link crosses" do
      expect(described_class.new(rank, chains, priority).call).to eq([%w[a b], %w[y x]])
    end

    it "keeps the order of the graph when nothing crosses" do
      straight = { 0 => %w[a x], 1 => %w[b y] }
      expect(described_class.new(rank, straight, priority).call).to eq([%w[a b], %w[x y]])
    end

    it "keeps a card with no link on its row where the graph has it" do
      with_alone = rank.merge("z" => 1)
      expect(described_class.new(with_alone, chains, priority.merge("z" => 4)).call.last).to include("z")
    end

    it "lists the rows from the top" do
      expect(described_class.new(rank, chains, priority).call.first).to eq(%w[a b])
    end

    it "orders the same graph in the same way every time" do
      expect(Array.new(2) { described_class.new(rank, chains, priority).call }.uniq.size).to eq(1)
    end
  end

  it "reaches no crossing on a graph that can be drawn without one" do
    rows = ordering::Ordering.new(rank, chains, { "a" => 0, "b" => 1, "x" => 2, "y" => 3 }).call
    expect(ordering::Crossings.count(rows, ordering::Segments.new(rank, chains).pairs)).to eq(0)
  end
end
