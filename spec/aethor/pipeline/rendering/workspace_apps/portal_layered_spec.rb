# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_layered"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalLayered do
  def layout_class = Aethor::Pipeline::Rendering::WorkspaceApps::PortalLayered::Layout

  describe described_class::Groups do
    subject(:groups) { described_class.new(graph) }

    let(:graph) do
      PortalGraphs.build(
        { "x" => :capability, "y" => :capability, "app:a" => :app, "db" => :capability, "lone" => :capability },
        [%w[x y], %w[app:a db]],
      )
    end

    it "puts the group with microservices first" do
      expect(groups.linked.map(&:first)).to eq([%w[app:a db], %w[x y]])
    end

    it "gives each group its own links" do
      expect(groups.linked.map { |_, pairs| pairs.map(&:index) }).to eq([[1], [0]])
    end

    it "lists the cards with no link apart" do
      expect(groups.alone).to eq(%w[lone])
    end
  end

  describe described_class::Layout do
    let(:graph) { PortalGraphs.stack("cart", "pay") }
    let(:layout) { layout_class.build(graph) }
    let(:row_of) { ->(id) { layout.positions.fetch(id).last } }
    let(:column_of) { ->(id) { layout.positions.fetch(id).first } }

    it "gives every card a place" do
      expect(layout.positions.keys).to eq(graph.nodes.map(&:id))
    end

    it "puts the ingress on top, the apps and the certificate under it and the database under the apps" do
      expect(%w[traefik app:cart app:pay mkcert postgres].map { |id| row_of.call(id) }).to eq([0, 1, 1, 1, 2])
    end

    it "sits the database between the apps that use it" do
      columns = %w[app:cart app:pay].map { |id| column_of.call(id) }
      expect(column_of.call("postgres")).to be_between(*columns.minmax)
    end

    it "sits the ingress over the middle of the cards it points at" do
      columns = %w[app:cart app:pay mkcert].map { |id| column_of.call(id) }
      expect(column_of.call("traefik")).to be_within(0.01).of(columns.sum / 3)
    end

    it "gives every card of a row its own place, a card's width apart" do
      columns = layout.positions.values.group_by(&:last).values.map { |spots| spots.map(&:first).sort }
      expect(columns.flat_map { |row| row.each_cons(2).map { |left, right| (right - left).round(3) } })
        .to all(be >= 1.0)
    end

    it "gives every link a route from its source to its target" do
      ends = layout.routes.map { |route| [route.first, route.last] }
      expect(ends).to eq(graph.edges.map { |edge| layout.positions.values_at(edge.source, edge.target) })
    end

    it "is read by the page as columns and rows" do
      expect(layout.to_h.keys).to eq(%i[nodes routes])
    end

    it "lays out the same graph in the same way every time" do
      expect(layout_class.build(PortalGraphs.stack("cart", "pay"))).to eq(layout)
    end

    it "lays out a graph with no card" do
      expect(layout_class.build(PortalGraphs.build({})).to_h).to eq({ nodes: {}, routes: [] })
    end

    context "when a link crosses rows" do
      let(:graph) do
        PortalGraphs.build({ "a" => :app, "b" => :capability, "c" => :capability }, [%w[a b], %w[b c], %w[a c]])
      end

      it "routes it through a point on each row between its cards" do
        expect(layout.routes.last.map(&:last)).to eq([0, 1, 2])
      end
    end

    context "when a card has no link" do
      let(:graph) { PortalGraphs.stack("cart", "pay", alone: %w[redis prometheus]) }

      it "puts it on a row of the graph" do
        rows = layout.positions.values_at("traefik", "postgres").map(&:last)
        expect(%w[redis prometheus].map { |id| row_of.call(id) }).to all(be_between(*rows.minmax))
      end

      it "puts it on the emptiest rows first" do
        expect(%w[redis prometheus].map { |id| row_of.call(id) }).to contain_exactly(0, 2)
      end

      it "puts it right beside the cards of its row" do
        expect(column_of.call("redis") - column_of.call("traefik"))
          .to be_within(0.001).of(1.0)
          .or be_within(0.001).of(-1.0)
      end

      it "keeps it inside the width of the graph when there is room" do
        columns = layout.positions.except("redis", "prometheus").values.map(&:first)
        expect(column_of.call("redis")).to be_between(*columns.minmax)
      end
    end

    context "when no card has a link" do
      let(:graph) { PortalGraphs.build({ "a" => :app, "b" => :capability, "c" => :capability, "d" => :capability }) }

      it "fills rows twice as wide as they are tall" do
        expect(layout.positions.values).to eq([[0.0, 0], [1.0, 0], [2.0, 0], [0.0, 1]])
      end
    end

    context "when there are several groups" do
      let(:graph) do
        PortalGraphs.build(
          { "x" => :capability, "y" => :capability, "app:a" => :app, "db" => :capability },
          [%w[x y], %w[app:a db]],
        )
      end

      it "puts them side by side, the one with microservices on the left, with room between them" do
        expect(column_of.call("x") - column_of.call("app:a")).to be >= 1.5
      end
    end

    context "when the graph is larger" do
      let(:graph) { PortalGraphs.stack("cart", "pay", "shop", "ship") }

      it "keeps the apps on one row, under the ingress" do
        expect(%w[cart pay shop ship].map { |app| row_of.call("app:#{app}") }.uniq).to eq([1])
      end

      it "lays out in a time the page can wait for" do
        started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        layout_class.build(graph)
        expect(Process.clock_gettime(Process::CLOCK_MONOTONIC) - started).to be < 2
      end
    end
  end
end
