# frozen_string_literal: true

require "aethor/presenters/local/status_table"
require "aethor/presenters/local/status_frame"

RSpec.describe Aethor::Presenters::Local::StatusTable do
  subject(:table) { described_class.new([*host, *workspace], StatusRows::TITLES, view) }

  let(:width) { nil }
  let(:shell) { instance_double(Thor::Shell::Color) }
  let(:view) { Aethor::Presenters::Local::StatusFrame::View.new(shell:, width:, titles: StatusRows::TITLES) }
  let(:host) { [Aethor::Presenters::Local::StatusRow.of_target(*StatusTargets.edge, StatusRows::TITLES)] }
  let(:workspace) { ComposeJson.stack.map { |data| StatusRows.row(data, StatusRows::TITLES) } }

  before do
    allow(shell).to receive(:set_color) do |text, *codes|
      "#{codes.map { |code| code == :bold ? "\e[1m" : code }.join}#{text}\e[0m"
    end
    AethorKit::Style.use_palette(AethorKit::Style::Palette.new(theme: :dark, truecolor: true))
  end

  after do
    AethorKit::Style.use_palette(nil)
  end

  describe "#lines" do
    it "titles the host's table over its first column" do
      expect(StatusRows.plain(table.lines(:host, host)).first.split).to eq(%w[HOST STATUS IMAGE PORTS])
    end

    it "titles the workspace's table" do
      expect(StatusRows.plain(table.lines(:workspace, workspace)).first.split.first).to eq("WORKSPACE")
    end

    it "starts each row with its led and its name" do
      expect(StatusRows.plain(table.lines(:host, host)).last).to start_with("● edge ")
    end

    it "lines up the columns of both tables" do
      starts = [table.lines(:host, host), table.lines(:workspace, workspace)]
        .map { |lines| StatusRows.plain(lines).last.index("Up") }
      expect(starts.uniq.size).to eq(1)
    end

    it "paints the led in the color of the state" do
      expect(table.lines(:host, host).last).to start_with("\e[38;2;79;209;165m●")
    end

    it "paints the titles bold" do
      expect(table.lines(:host, host).first).to start_with("\e[1mHOST")
    end

    context "with a terminal too narrow for the ports" do
      let(:width) { 45 }

      it "wraps them under their column" do
        expect(StatusRows.plain(table.lines(:workspace, workspace)).last.strip).to eq("443→443")
      end
    end
  end
end
