# frozen_string_literal: true

require "aethor/presenters/local/status_row"
require "aethor/extensions/target"

RSpec.describe Aethor::Presenters::Local::StatusRow do
  let(:titles) { %w[STATUS IMAGE PORTS] }
  let(:container) { StatusRows.container(ComposeJson.stack.first) }
  let(:docs) { { state: :current, summary: "The docs site is current" } }
  let(:report) { StatusTargets.report(**docs) }

  describe ".of_container" do
    subject(:row) { described_class.of_container(container, titles) }

    it "takes the name of its service" do
      expect(row.name).to eq("cart")
    end

    it "takes its cells under each column" do
      expect(row.values(titles)).to eq(["Up 11 minutes (healthy)", "image-cart", "3000"])
    end

    it "lights its led in the role of its state" do
      expect(row.led).to eq(:ok)
    end
  end

  describe ".not_created" do
    subject(:row) { described_class.not_created("core", titles) }

    it "says the service has no container yet" do
      expect(row.values(titles)).to eq(["Not created", "—", "—"])
    end

    it "keeps its led off" do
      expect(row.label).to eq("○ core")
    end
  end

  describe ".of_target" do
    it "takes the cells the target gives" do
      console = StatusTargets.report(uptime: "Up 12 minutes", image: :process, ports: "57535")
      expect(described_class.of_target("console", console, titles).values(titles))
        .to eq(["Up 12 minutes", "N/A - Process", "57535"])
    end

    it "shows its summary and dashes when it gives no cell" do
      expect(described_class.of_target("docs", report, titles).values(titles))
        .to eq(["The docs site is current", "—", "—"])
    end

    it "turns its led red when it is not healthy" do
      expect(described_class.of_target("docs", report.with(healthy: false), titles).led).to eq(:error)
    end
  end

  describe "#with_target" do
    subject(:row) { described_class.of_container(container, titles) }

    it "says the target's state after its status" do
      expect(row.with_target(report).cells.fetch("STATUS")).to eq("Up 11 minutes (healthy) · current")
    end

    it "keeps its led while the target is healthy" do
      expect(row.with_target(report).led).to eq(:ok)
    end

    it "turns its led red when the target is not" do
      expect(row.with_target(report.with(healthy: false)).led).to eq(:error)
    end
  end

  describe "#merged" do
    subject(:row) { described_class.of_container(container, titles) }

    it "merges the target of its service" do
      expect(row.merged("cart" => report).cells.fetch("STATUS")).to end_with("· current")
    end

    it "stays as it is without one" do
      expect(row.merged("docs" => report)).to eq(row)
    end
  end

  describe "#role" do
    it "paints an off led in Fog" do
      expect(described_class.not_created("core", titles).role).to eq(:muted)
    end
  end

  describe "#values" do
    it "leaves blank a column it has no cell for" do
      expect(described_class.not_created("core", titles).values(%w[STATUS NAME])).to eq(["Not created", ""])
    end
  end

  describe "#grid_cells" do
    it "starts with its led and its name" do
      expect(described_class.not_created("core", titles).grid_cells(%w[STATUS])).to eq(["○ core", "Not created"])
    end
  end
end
