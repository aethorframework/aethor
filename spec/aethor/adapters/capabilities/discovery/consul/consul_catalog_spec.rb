# frozen_string_literal: true

require "aethor/adapters/capabilities/discovery/consul/consul_catalog"

RSpec.describe Aethor::Adapters::Capabilities::Discovery::Consul::ConsulCatalog do
  let(:http) { instance_double(Net::HTTP) }

  let(:bodies) do
    {
      "/v1/catalog/services" => JSON.generate("consul" => [], "cart" => []),
      "/v1/health/service/cart" => JSON.generate([health_row]),
    }
  end

  let(:health_row) do
    {
      "Service" => { "Service" => "cart", "ID" => "cart-1", "Address" => "", "Port" => 3000 },
      "Node" => { "Address" => "10.0.0.2" },
      "Checks" => [{ "Status" => "passing" }, { "Status" => "warning" }],
    }
  end

  before do
    allow(Net::HTTP).to receive(:start).and_yield(http)
    allow(http).to receive(:request) do |request|
      instance_double(Net::HTTPOK, value: nil, body: bodies.fetch(request.path))
    end
  end

  describe ".entries" do
    subject(:entries) { described_class.entries(base_url: "http://127.0.0.1:8500") }

    it "lists the instances of every service except Consul itself" do
      expect(entries.map(&:service)).to eq(["cart"])
    end

    it "falls back to the node address and keeps the worst check status" do
      expect(entries.first).to have_attributes(address: "10.0.0.2", port: 3000, status: "warning")
    end

    it "raises UnavailableError when the body is not JSON" do
      bodies["/v1/catalog/services"] = "<html>"
      expect { entries }.to raise_error(described_class::UnavailableError)
    end

    it "raises UnavailableError when Consul cannot be reached" do
      allow(Net::HTTP).to receive(:start).and_raise(Errno::ECONNREFUSED)
      expect { entries }.to raise_error(described_class::UnavailableError)
    end
  end

  describe "Entry.from_health_row" do
    it "reports unknown without checks" do
      entry = described_class::Entry.from_health_row(health_row.merge("Checks" => []))
      expect(entry.status).to eq("unknown")
    end
  end
end
