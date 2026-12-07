# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_routes"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalRoutes do
  def routes = Aethor::Pipeline::Rendering::WorkspaceApps::PortalRoutes

  def orthogonal(*paths) = routes::Orthogonal.route({ nodes: {}, routes: paths })

  describe described_class::Placed do
    it "keeps the routes of the placement" do
      expect(described_class.route({ nodes: {}, routes: [[[0, 0], [1, 1]]] })).to eq([[[0, 0], [1, 1]]])
    end
  end

  describe described_class::Stretch do
    let(:straight) do
      [[[0, 0], [1, 0]], [[0, 0], [0, 1]], [[0, 0], [1, 1]]]
        .map { |from, to| described_class.new(from:, to:).straight? }
    end

    it "tells which way it runs between rows" do
      expect([[0, 0], [0, 2]].each_cons(2).map { |from, to| described_class.new(from:, to:).direction }).to eq([1])
    end

    it "is straight along a row or down a column" do
      expect(straight).to eq([true, true, false])
    end
  end

  describe described_class::Orthogonal do
    it "runs a link down, across halfway between the rows and down" do
      expect(orthogonal([[0, 0], [1, 1]])).to eq([[[0, 0], [0, 0.5], [1, 0.5], [1, 1]]])
    end

    it "runs a link straight down a column" do
      expect(orthogonal([[1, 0], [1, 1]])).to eq([[[1, 0], [1, 1]]])
    end

    it "runs a link down the column between ends almost one above the other, without a small jog" do
      expect(orthogonal([[1, 0], [1.2, 1]])).to eq([[[1, 0], [1.1, 0.5], [1.2, 1]]])
    end

    it "runs a link straight along a row" do
      expect(orthogonal([[0, 1], [2, 1]])).to eq([[[0, 1], [2, 1]]])
    end

    it "runs a link that goes up across the gap above its start" do
      expect(orthogonal([[0, 1], [1, 0]])).to eq([[[0, 1], [0, 0.5], [1, 0.5], [1, 0]]])
    end

    it "lets the links from one card share its bar, a bus" do
      bars = orthogonal([[1, 0], [0, 1]], [[1, 0], [2, 1]]).map { |route| route[1].last }
      expect(bars.uniq).to eq([0.5])
    end

    it "lets the links into one card meet on its bar" do
      bars = orthogonal([[0, 1], [1, 2]], [[2, 1], [1, 2]]).map { |route| route[1].last }
      expect(bars.uniq).to eq([1.5])
    end

    it "gives links into different cards of a gap their own bars, the leftmost on top" do
      first, second = orthogonal([[0, 0], [1, 1]], [[0, 0], [3, 1]], [[2, 0], [1, 1]], [[2, 0], [3, 1]])
      expect([first[1].last, second[1].last]).to eq([0.35, 0.65])
    end

    it "goes through every point of a placed route, turning at each" do
      route = orthogonal([[0, 0], [1, 1], [1, 2]]).first
      expect(route).to eq([[0, 0], [0, 0.5], [1, 0.5], [1, 1], [1, 2]])
    end
  end
end
