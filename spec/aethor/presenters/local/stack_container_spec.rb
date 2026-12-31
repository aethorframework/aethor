# frozen_string_literal: true

require "aethor/presenters/local/stack_container"

RSpec.describe Aethor::Presenters::Local::StackContainer do
  subject(:container) { described_class.from_json(data) }

  let(:data) { ComposeJson.stack.last }

  let(:udp) do
    ComposeJson.container(
      "dns",
      "Up",
      "Publishers" => [{ "TargetPort" => 53, "PublishedPort" => 5353, "Protocol" => "udp" }],
    )
  end

  it "reads the published ports once for IPv4 and IPv6" do
    expect(container.ports).to eq("80→80, 443→443")
  end

  it "reads a port that is not published as its number" do
    expect(described_class.from_json(ComposeJson.stack.first).ports).to eq("3000")
  end

  it "marks the protocol of a port that is not TCP" do
    expect(described_class.from_json(udp).ports).to eq("5353→53/udp")
  end

  it "takes the quotes off the command" do
    expect(container.command).to eq("/traefik.sh")
  end

  it "gives each column its cell" do
    expect(container.cells(%w[SERVICE STATUS])).to eq(["traefik", "Up 11 minutes"])
  end

  it "colors the names in Ice, the state by its health and the rest in Fog" do
    expect(container.roles(%w[NAME STATUS IMAGE])).to eq(%i[strong ok muted])
  end

  it "colors a service that is unhealthy in coral" do
    unhealthy = ComposeJson.container("a", "Up", "Health" => "unhealthy")
    expect(described_class.from_json(unhealthy).roles(%w[STATUS])).to eq(%i[error])
  end

  it "colors a service that is starting in amber" do
    starting = ComposeJson.container("a", "Up", "Health" => "starting")
    expect(described_class.from_json(starting).roles(%w[STATUS])).to eq(%i[warning])
  end

  it "colors a service that exited in coral" do
    exited = ComposeJson.container("a", "Exited (1)", "State" => "exited")
    expect(described_class.from_json(exited).roles(%w[STATUS])).to eq(%i[error])
  end

  it "keeps the name and tag of a pulled image" do
    expect(container.image).to eq("image-traefik")
  end

  it "shows an image built here by the first 8 of its id" do
    built = ComposeJson.container("cart", "Up", "Image" => "sha256:866f684ad6672b108ee4d812475d12a6")
    expect(described_class.from_json(built).image).to eq("built 866f684a")
  end

  it "keeps its labels, which say the configuration it was created from" do
    labelled = ComposeJson.container("cart", "Up", "Labels" => "a=1,b=2")
    expect(described_class.from_json(labelled).labels).to eq("a=1,b=2")
  end

  describe "#running?" do
    it { is_expected.to be_running }

    it "is false for a service that exited" do
      expect(described_class.from_json(ComposeJson.container("a", "Exited (0)", "State" => "exited")))
        .not_to be_running
    end
  end

  describe "#led" do
    it "is the role of its state while it runs" do
      expect(container.led).to eq(:ok)
    end

    it "is off for a service that exited" do
      expect(described_class.from_json(ComposeJson.container("a", "Exited (0)", "State" => "exited")).led).to eq(:off)
    end

    it "is coral for a service that restarts" do
      expect(described_class.from_json(ComposeJson.container("a", "Restarting", "State" => "restarting")).led)
        .to eq(:error)
    end
  end
end
