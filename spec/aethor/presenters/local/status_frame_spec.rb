# frozen_string_literal: true

require "aethor/presenters/local/status_frame"
require "aethor/presenters/local/status_sections"

RSpec.describe Aethor::Presenters::Local::StatusFrame do
  subject(:frame) { described_class.new(header:, sections:, problems:, view:) }

  let(:host_url) { "https://console.aethor.localhost" }
  let(:view) { described_class::View.new(shell: RecordingShell.new, width: nil, titles: StatusRows::TITLES) }
  let(:problems) { [] }

  let(:source) do
    containers = ComposeJson.stack.map { |data| StatusRows.container(data) }
    Aethor::Presenters::Local::StatusSections::Source.new(containers:, services: [], targets: [StatusTargets.edge])
  end

  def sections = Aethor::Presenters::Local::StatusSections.new(source, StatusRows::TITLES).sections

  def header = described_class::Header.new(**StatusRows::HEADER, host_url:)

  def plain = StatusRows.plain(frame.lines)

  describe "#lines" do
    it "titles the frame with the workspace and its profile" do
      expect(plain.first).to end_with(" · kataxna · default")
    end

    it "gives the host's address" do
      expect(plain[1]).to eq("        host  https://console.aethor.localhost")
    end

    it "gives the workspace's" do
      expect(plain[2]).to eq("   workspace  https://kataxna.localhost/")
    end

    it "puts the host's table, then the workspace's, a blank line around each" do
      expect(plain.map { |line| line.split.first }.values_at(3, 4, 6, 7)).to eq([nil, "HOST", nil, "WORKSPACE"])
    end

    it "ends with the last row while nothing is wrong" do
      expect(plain.last).to start_with("● traefik")
    end

    context "without an address of the host" do
      let(:host_url) { nil }

      it "leaves its line out" do
        expect(plain[1]).to start_with("   workspace")
      end
    end

    context "without the host's targets" do
      let(:source) do
        Aethor::Presenters::Local::StatusSections::Source.new(containers: [], services: %w[cart], targets: [])
      end

      it "leaves the host's table out" do
        expect(plain).not_to include(a_string_starting_with("HOST"))
      end
    end

    context "with a problem" do
      let(:problems) do
        [described_class::Problem.new(state: :outdated, text: "render is behind workspace.yml.", command: "aethor up")]
      end

      it "says it after the tables, with the command to run" do
        expect(plain.last).to eq("    outdated  render is behind workspace.yml. Run: aethor up")
      end
    end

    context "with a problem that names no command" do
      let(:problems) { [described_class::Problem.new(state: :error, text: "The edge did not start", command: nil)] }

      it "says what it is" do
        expect(plain.last).to eq("       error  The edge did not start")
      end
    end
  end

  describe described_class::Problem do
    it "is made of a target's state, summary and fix" do
      expect(described_class.of(StatusTargets.stale_docs.last))
        .to have_attributes(state: :stale, text: "The docs are stale.", command: "aethor rebuild docs")
    end
  end
end
