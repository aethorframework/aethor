# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/apps_portal"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalModel do
  let(:model) do
    described_class::Model.new(
      schema_version: described_class::SCHEMA_VERSION,
      texts: { title: "Apps" },
      applications: [],
      capabilities: [{ id: "traefik", state: :link }, { id: "redis", state: :inactive }],
      sites: [],
      section_titles: {},
      legend_roles: [],
      labels: { zoom_label: "Zoom" },
      layout_choices: [{ name: "layered", label: "Layers", hint: "Rows", pressed: true }],
      header: { actions: [{ id: "theme", label: "Dark mode" }] },
      graph: { "nodes" => [], "edges" => ["<b>"] },
    )
  end

  describe "::Model" do
    it "lists the capabilities with an active adapter as running" do
      expect(model.running.map { |card| card.fetch(:id) }).to eq(["traefik"])
    end

    it "lists the capabilities with no active adapter as available" do
      expect(model.available.map { |card| card.fetch(:id) }).to eq(["redis"])
    end
  end

  describe "::SCHEMA_VERSION" do
    it "is the version of the shape with the header and the fields of a node" do
      expect(described_class::SCHEMA_VERSION).to eq(3)
    end
  end

  describe "::Locals.build" do
    let(:locals) { described_class::Locals.build(model) }

    it "keeps the texts of the model" do
      expect(locals).to include(title: "Apps")
    end

    it "keeps the labels of the model" do
      expect(locals).to include(zoom_label: "Zoom")
    end

    it "keeps the header of the model" do
      expect(locals.fetch(:header)).to eq(actions: [{ id: "theme", label: "Dark mode" }])
    end

    it "gives the page the way to draw an icon" do
      expect(locals.fetch(:icon_svg).call("open")).to start_with("<svg")
    end

    it "writes the graph as JSON that is safe inside a script element" do
      expect(locals.fetch(:architecture_data)).to eq('{"nodes":[],"edges":["\u003cb>"]}')
    end

    it "turns a layout choice into the button of its preset" do
      expect(locals.fetch(:layout_choices).first.name).to eq("layered")
    end
  end
end
