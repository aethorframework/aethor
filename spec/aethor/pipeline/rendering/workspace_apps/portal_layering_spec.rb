# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_layering"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalLayering do
  def layering = Aethor::Pipeline::Rendering::WorkspaceApps::PortalLayering

  def rank(ids, *links) = layering::Ranking.new(ids, pairs(*links)).call

  def pairs(*links)
    links.each_with_index.map { |(source, target), index| layering::Pair.new(index:, source:, target:) }
  end

  describe described_class::Ranking do
    it "puts the ingress on top, the apps under it and the database under them" do
      links = [%w[traefik cart], %w[traefik pay], %w[cart postgres], %w[pay postgres]]

      expect(rank(%w[traefik cart pay postgres], *links))
        .to eq("traefik" => 0, "cart" => 1, "pay" => 1, "postgres" => 2)
    end

    it "puts a card one row under the lowest card that points at it" do
      expect(rank(%w[a b c], %w[a b], %w[b c], %w[a c]).fetch("c")).to eq(2)
    end

    it "brings a card nothing points at down to the row above the highest card it points at" do
      expect(rank(%w[a b c d], %w[a b], %w[b c], %w[d c]).fetch("d")).to eq(1)
    end

    it "starts the top row at 0" do
      expect(rank(%w[a b], %w[a b]).values.min).to eq(0)
    end

    it "ranks every card of a cycle, breaking it at the first card of the group" do
      expect(rank(%w[a b c], %w[a b], %w[b c], %w[c a])).to eq("a" => 0, "b" => 1, "c" => 2)
    end

    it "ignores a link from a card to itself" do
      expect(rank(%w[a b], %w[a a], %w[a b])).to eq("a" => 0, "b" => 1)
    end
  end

  describe described_class::Chains do
    let(:links) { pairs(%w[a b], %w[a c], %w[b c]) }
    let(:result) { described_class.new({ "a" => 0, "b" => 1, "c" => 2 }, links).call }

    it "joins cards on next rows directly" do
      expect(result.last.fetch(0)).to eq(%w[a b])
    end

    it "gives a link across rows a point on each row between its cards" do
      expect(result.last.fetch(1)).to eq(%w[a ~1.1 c])
    end

    it "ranks each point on the row it crosses" do
      expect(result.first.fetch("~1.1")).to eq(1)
    end

    it "keeps the rank of the cards" do
      expect(result.first.values_at("a", "b", "c")).to eq([0, 1, 2])
    end

    it "runs a link that goes up through its points from the bottom" do
      upward = described_class.new({ "a" => 0, "c" => 2 }, pairs(%w[c a])).call
      expect(upward.last.fetch(0)).to eq(%w[c ~0.1 a])
    end

    it "tells a point from a card" do
      expect([described_class.point?("~1.1"), described_class.point?("app:cart")]).to eq([true, false])
    end
  end
end
