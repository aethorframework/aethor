# frozen_string_literal: true

require "json"
require "aethor/presenters/local/stack_services"

RSpec.describe Aethor::Presenters::Local::StackServices do
  subject(:table) { described_class.render(output, described_class::View.new(shell:, width:, titles:)) }

  let(:shell) { instance_double(Thor::Shell::Color) }
  let(:width) { nil }
  let(:titles) { described_class::BRIEF }
  let(:output) { ComposeJson.stack.map(&:to_json).join("\n") }

  def plain
    table.gsub(/\e\[[0-9;]*m/, "")
  end

  before do
    # Wraps the text in the escape codes it is given, as Thor does on a terminal.
    allow(shell).to receive(:set_color) do |text, *codes|
      "#{codes.map { |code| code == :bold ? "\e[1m" : code }.join}#{text}\e[0m"
    end
    AethorKit::Style.use_palette(AethorKit::Style::Palette.new(theme: :dark, truecolor: true))
  end

  after do
    AethorKit::Style.use_palette(nil)
  end

  it "shows the service, its state, its image and its ports" do
    expect(plain.lines.first.split).to eq(%w[SERVICE STATUS IMAGE PORTS])
  end

  it "reads the ports as published→target, once for IPv4 and IPv6" do
    expect(plain.lines.last).to end_with("80→80, 443→443")
  end

  it "shows a port that is not published as its number" do
    expect(plain.lines[1].chomp).to end_with("3000")
  end

  it "paints the state of a healthy service in mint" do
    expect(table).to include("[38;2;79;209;165mUp 11 minutes (healthy)")
  end

  it "paints the titles in the accent of the brand" do
    expect(table.lines.first).to include("[38;2;142;119;255m")
  end

  context "with a service that is not running" do
    let(:output) { ComposeJson.container("a", "Exited (1)", "State" => "exited").to_json }

    it "paints its state in coral" do
      expect(table).to include("[38;2;255;107;122mExited (1)")
    end
  end

  context "with a service that is starting" do
    let(:output) { ComposeJson.container("a", "Up 1s (health: starting)", "Health" => "starting").to_json }

    it "paints its state in amber" do
      expect(table).to include("[38;2;204;119;5mUp 1s (health: starting)")
    end
  end

  context "with -v" do
    let(:titles) { described_class::FULL }

    it "shows every column" do
      expect(plain.lines.first.split).to eq(%w[NAME SERVICE IMAGE COMMAND CREATED STATUS PORTS])
    end

    it "shows the command without the quotes of compose" do
      expect(plain).to include("/cart.sh ")
    end
  end

  context "when compose prints an array" do
    let(:output) { ComposeJson.stack.to_json }

    it "reads it as well" do
      expect(plain.lines.size).to eq(3)
    end
  end

  context "when the terminal is narrow" do
    let(:width) { 45 }

    it "wraps the ports under their column, without cutting them" do
      expect(plain.lines.last(2).map(&:rstrip)).to match([end_with("80→80,"), "#{" " * 36}443→443"])
    end

    it "keeps every line within the width" do
      expect(plain.lines.map { |line| line.chomp.size }.max).to be <= width
    end
  end

  context "when the terminal is too narrow for the table" do
    let(:width) { 40 }
    let(:titles) { described_class::FULL }

    it "drops the columns that matter least" do
      expect(plain.lines.first.split).to eq(%w[SERVICE STATUS PORTS])
    end
  end

  context "without containers" do
    let(:output) { "[]" }

    it { is_expected.to eq("") }
  end

  context "when the output is a table of compose" do
    let(:output) { "NAME   IMAGE\nweb-1  nginx\n" }

    it { is_expected.to be_nil }
  end
end
