# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_layouts"
require "aethor/pipeline/rendering/workspace_apps/schema"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalLayouts do
  let(:graph) { PortalGraphs.stack("cart", "pay", alone: %w[redis]) }

  it "starts with the layered preset, then the lanes and the orthogonal ones" do
    expect(described_class.all.map(&:name)).to eq(%w[layered lanes orthogonal])
  end

  it "lets two presets share a placement and differ in their routing" do
    layered, _, orthogonal = described_class.all
    expect([layered.placement == orthogonal.placement, layered.routing == orthogonal.routing])
      .to eq([true, false])
  end

  it "gives every preset its own name" do
    expect(described_class.all.map(&:name).uniq.size).to eq(described_class.all.size)
  end

  it "lays the graph out with every preset, in order" do
    expect(described_class.lay_out(graph).map { |layout| layout.fetch(:name) }).to eq(described_class.all.map(&:name))
  end

  describe described_class::Style do
    it "is read by the page as gaps, rise and the kind of line" do
      expect(described_class.new(gap_x: 1, gap_y: 2, rise: 0.5, line: "straight").to_h)
        .to eq(gap: { x: 1, y: 2 }, rise: 0.5, line: "straight")
    end
  end

  # The contract every preset keeps; a new preset is checked by these examples as it is added.
  described_class.all.each do |preset|
    describe "the #{preset.name} preset" do
      let(:laid_out) { preset.lay_out(graph) }
      let(:places) { laid_out.fetch(:nodes) }

      it "gives every card of the graph a place, and nothing else" do
        expect(places.keys).to match_array(graph.nodes.map(&:id))
      end

      it "gives every card its own place" do
        expect(places.values.uniq.size).to eq(places.size)
      end

      it "gives every place as a column and a row" do
        expect(places.values).to all(match([be_a(Numeric), be_a(Numeric)]))
      end

      it "gives every link a route from its source to its target, in the order of the links" do
        ends = laid_out.fetch(:routes).map { |route| [route.first, route.last] }
        expect(ends).to eq(graph.edges.map { |edge| places.values_at(edge.source, edge.target) })
      end

      it "says how the page draws it" do
        expect(laid_out.slice(:gap, :rise, :line).keys).to eq(%i[gap rise line])
      end

      it "draws its lines in a way the page knows" do
        expect(described_class::LINES).to include(laid_out.fetch(:line))
      end

      it "gives each band, if it has any, a name and a row a card is on" do
        rows = places.values.map(&:last)
        expect(laid_out.fetch(:bands, []).map { |band| [band.fetch(:label), rows.include?(band.fetch(:row))] })
          .to all(match([be_a(String), be(true)]))
      end

      it "has a label in the apps portal locale" do
        expect(I18n.exists?("pipeline.rendering.workspace_apps.apps_portal.layouts.#{preset.name}", :en))
          .to be(true)
      end

      it "has an icon partial" do
        expect(File)
          .to be_file(Aethor::Pipeline::Rendering::WorkspaceApps::Schema::Templates.partial(preset.icon_partial))
      end

      it "lays out a graph with no card" do
        expect(preset.lay_out(PortalGraphs.build({})).slice(:nodes, :routes)).to eq(nodes: {}, routes: [])
      end
    end
  end
end
