# frozen_string_literal: true

require "aethor/presenters/local/status_sections"

RSpec.describe Aethor::Presenters::Local::StatusSections do
  subject(:builder) { described_class.new(source, %w[STATUS IMAGE PORTS]) }

  let(:services) { %w[cart core] }
  let(:targets) { [StatusTargets.edge, StatusTargets.docs] }
  let(:source) { described_class::Source.new(containers:, services:, targets:) }

  let(:containers) do
    [ComposeJson.container("docs", "Up 3 hours"), *ComposeJson.stack].map { |data| StatusRows.container(data) }
  end

  def rows(scope) = builder.sections.find { |section| section.scope == scope }.rows

  def status_of(name) = rows(:workspace).find { |row| row.name == name }.cells.fetch("STATUS")

  describe "#sections" do
    it "has the host's table, then the workspace's" do
      expect(builder.sections.map(&:scope)).to eq(%i[host workspace])
    end

    it "puts the host's targets in the host's table" do
      expect(rows(:host).map(&:name)).to eq(%w[edge])
    end

    it "lists every service of the workspace by name, those without a container too" do
      expect(rows(:workspace).map(&:name)).to eq(%w[cart core docs traefik])
    end

    it "says a service has no container yet" do
      expect(status_of("core")).to eq("Not created")
    end

    it "merges a target into the row of its Compose service" do
      expect(status_of("docs")).to eq("Up 3 hours · current")
    end

    context "with a target of the workspace that is no service of it" do
      let(:targets) { [["notes", StatusTargets.report(summary: "Notes are current")]] }

      it "gives it a row of its own" do
        expect(status_of("notes")).to eq("Notes are current")
      end
    end

    context "with a container behind the render" do
      let(:source) { described_class::Source.new(containers:, services:, targets:, drifted: %w[traefik]) }

      it "turns the led of its row red" do
        expect(rows(:workspace).find { |row| row.name == "traefik" }.led).to eq(:error)
      end
    end

    context "with a target whose service has no container" do
      let(:containers) { ComposeJson.stack.map { |data| StatusRows.container(data) } }
      let(:services) { %w[docs] }

      it "merges it into the row of the service" do
        expect(status_of("docs")).to eq("Not created · current")
      end
    end
  end

  describe "#problems" do
    it "has none while every target is healthy" do
      expect(builder.problems).to eq([])
    end

    context "with a container behind the render" do
      let(:source) { described_class::Source.new(containers:, services:, targets:, drifted: %w[traefik]) }

      it "says it as a problem" do
        expect(builder.problems.map(&:text)).to eq(["traefik runs an older configuration"])
      end
    end

    context "with a target that is not healthy" do
      let(:targets) { [StatusTargets.stale_docs] }

      it "names its state, its summary and its fix" do
        expect(builder.problems.first)
          .to have_attributes(state: :stale, text: "The docs are stale.", command: "aethor rebuild docs")
      end
    end
  end
end
