# frozen_string_literal: true

require "aethor/presenters/local/stack_table"

RSpec.describe Aethor::Presenters::Local::StackTable do
  subject(:painted) { described_class.paint(table, shell:) }

  let(:shell) { instance_double(Thor::Shell::Color) }
  let(:plain) { painted.gsub(/\e\[[0-9;]*m/, "") }

  let(:table) do
    <<~TABLE
      NAME           SERVICE   STATUS                      PORTS
      sample-cart-1  cart      Up 59 seconds (healthy)     3000/tcp
      sample-db-1    postgres  Up 1 minute (unhealthy)     5432/tcp
      sample-web-1   web       Restarting (1) 3 seconds    80/tcp
      sample-job-1   job       Created                     none
    TABLE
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

  it "keeps the table as it came once the colors are taken out" do
    expect(plain).to eq(table.chomp)
  end

  it "paints the header in the accent of the brand" do
    expect(painted.lines.first).to include("[38;2;142;119;255m", "NAME")
  end

  it "paints a healthy state in mint" do
    expect(painted).to include("[38;2;79;209;165mUp 59 seconds (healthy)")
  end

  it "paints an unhealthy or restarting state in coral" do
    expect(painted.scan("[38;2;255;107;122m").size).to eq(2)
  end

  it "paints a state that has not started in amber" do
    expect(painted).to include("[38;2;204;119;5mCreated")
  end

  it "leaves text that is not a table as it came" do
    expect(described_class.paint("no configuration file provided", shell:)).to eq("no configuration file provided")
  end
end
