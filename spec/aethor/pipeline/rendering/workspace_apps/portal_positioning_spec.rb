# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_positioning"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalPositioning do
  def workspace_apps = Aethor::Pipeline::Rendering::WorkspaceApps

  def place(rank, chains)
    rows = rank.keys.group_by { |key| rank.fetch(key) }.sort.map(&:last)
    workspace_apps::PortalPositioning::Positioning
      .new(rows, workspace_apps::PortalOrdering::Segments.new(rank, chains))
      .call
  end

  describe described_class::Room do
    it "keeps a card's width between two cards" do
      expect(described_class.packed(%w[a b c])).to eq([0.0, 1.0, 2.0])
    end

    it "keeps less room around the points of a link" do
      expect(described_class.packed(%w[a ~0.1 b])).to eq([0.0, 0.62, 1.24])
    end

    it "lets a point pull harder than a card" do
      expect(described_class.weight("~0.1")).to be > described_class.weight("a")
    end
  end

  describe described_class::Isotonic do
    it "keeps places that already go up from left to right" do
      expect(described_class.fit([0.0, 1.0, 3.0], [1.0, 1.0, 1.0])).to eq([0.0, 1.0, 3.0])
    end

    it "puts a run that would go down at its mean" do
      expect(described_class.fit([2.0, 0.0], [1.0, 1.0])).to eq([1.0, 1.0])
    end

    it "weighs the mean of a run" do
      expect(described_class.fit([3.0, 0.0], [2.0, 1.0])).to eq([2.0, 2.0])
    end
  end

  describe described_class::Positioning do
    it "centres a card over the two it points at" do
      spots = place({ "a" => 0, "x" => 1, "y" => 1 }, { 0 => %w[a x], 1 => %w[a y] })
      expect(spots.fetch("a")).to eq((spots.fetch("x") + spots.fetch("y")) / 2)
    end

    it "centres a card under the two that point at it" do
      spots = place({ "a" => 0, "b" => 0, "db" => 1 }, { 0 => %w[a db], 1 => %w[b db] })
      expect(spots.fetch("db")).to eq(0.5)
    end

    it "puts a card right under the only one it links to" do
      spots = place({ "a" => 0, "b" => 1 }, { 0 => %w[a b] })
      expect(spots.fetch("a")).to eq(spots.fetch("b"))
    end

    it "keeps a card's width between the cards of a row" do
      spots = place({ "a" => 0, "x" => 1, "y" => 1, "z" => 1 }, { 0 => %w[a x], 1 => %w[a y], 2 => %w[a z] })
      expect(spots.values_at("x", "y", "z").each_cons(2).map { |left, right| (right - left).round(3) })
        .to all(be >= 1.0)
    end

    it "starts the leftmost key at 0" do
      expect(place({ "a" => 0, "x" => 1, "y" => 1 }, { 0 => %w[a x], 1 => %w[a y] }).values.min).to eq(0.0)
    end

    it "keeps a link through several rows straight under its card" do
      spots = place({ "a" => 0, "~0.1" => 1, "b" => 2 }, { 0 => %w[a ~0.1 b] })
      expect(spots.values.uniq).to eq([0.0])
    end
  end
end
