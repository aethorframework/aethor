# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_lanes"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalLanes do
  describe described_class::Lane do
    let(:node) { PortalGraphs::Architecture::Node }

    let(:capabilities) do
      lane = described_class.new(name: "data", capabilities: %w[database], apps: false)
      [
        lane.takes?(node.new(id: "postgres", kind: :capability, capability: "database")),
        lane.takes?(node.new(id: "redis", kind: :capability, capability: "cache"))
      ]
    end

    it "takes the cards of the capabilities it names" do
      expect(capabilities).to eq([true, false])
    end

    it "takes the microservices when it is their lane" do
      lane = described_class.new(name: "services", capabilities: [], apps: true)
      expect(lane.takes?(node.new(id: "app:cart", kind: :app))).to be(true)
    end

    it "shows its name from the locale" do
      expect(described_class.new(name: "edge", capabilities: [], apps: false).label).to eq("Edge")
    end
  end

  it "names the role of a card by its lane" do
    expect([described_class.role(kind: :app), described_class.role(kind: :capability, capability: "cache")])
      .to eq(%w[services data])
  end

  it "lists in the legend the lanes of the roles shown, from the top" do
    expect(described_class.legend(%w[data edge]).map(&:name)).to eq(%w[edge data])
  end

  describe described_class::Layout do
    let(:graph) { PortalGraphs.stack("cart", "pay", alone: %w[redis prometheus]) }
    let(:layout) { described_class.build(graph) }
    let(:row_of) { ->(id) { layout.positions.fetch(id).last } }

    it "puts the ingress and the certificate in the edge lane, on top" do
      expect(%w[traefik mkcert].map { |id| row_of.call(id) }).to eq([0, 0])
    end

    it "puts the microservices in the lane under it" do
      expect(%w[app:cart app:pay].map { |id| row_of.call(id) }).to eq([1, 1])
    end

    it "puts what keeps data in the data lane, linked or not" do
      expect(%w[postgres redis].map { |id| row_of.call(id) }).to eq([2, 2])
    end

    it "puts what watches the stack in the observability lane, at the bottom" do
      expect(row_of.call("prometheus")).to eq(3)
    end

    it "gives a band to each lane that has cards, with its name and its role" do
      expect(layout.bands).to eq(
        %w[Edge Services Data Observability].each_with_index.map do |label, row|
          { label:, row:, role: label.downcase }
        end,
      )
    end

    it "leaves out a lane with no card" do
      bands = described_class.build(PortalGraphs.stack("cart")).bands
      expect(bands.map { |band| band.fetch(:label) }).to eq(%w[Edge Services Data])
    end

    it "centres the cards of each lane" do
      columns = %w[app:cart app:pay].map { |id| layout.positions.fetch(id).first }
      expect(columns).to eq([-0.5, 0.5])
    end

    it "keeps inside each lane the order of the layered layout" do
      layered = Aethor::Pipeline::Rendering::WorkspaceApps::PortalLayered::Layout.build(graph).positions
      expect(%w[app:cart app:pay].sort_by { |id| layout.positions.fetch(id).first })
        .to eq(%w[app:cart app:pay].sort_by { |id| layered.fetch(id).first })
    end

    it "joins each link from its source to its target" do
      expect(layout.routes.first).to eq(layout.positions.values_at("traefik", "mkcert"))
    end

    it "puts a card whose capability no lane names in the platform lane, last" do
      graph = PortalGraphs.build({ "app:cart" => :app, "odd" => :capability })
      expect(described_class.build(graph).bands.last).to eq(label: "Platform", row: 1, role: "platform")
    end

    it "is read by the page with its bands" do
      expect(layout.to_h.keys).to eq(%i[nodes routes bands])
    end
  end
end
