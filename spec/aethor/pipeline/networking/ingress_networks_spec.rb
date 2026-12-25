# frozen_string_literal: true

require "aethor/pipeline/networking/ingress_networks"

RSpec.describe Aethor::Pipeline::Networking::IngressNetworks do
  describe ".alias_for" do
    it "names the ingress after its namespace" do
      expect(described_class.alias_for("cart")).to eq("cart-ingress")
    end
  end

  describe "#join" do
    subject(:joined) { described_class.new(names:, namespace: "cart").join(compose, service) }

    let(:compose) { { services: { traefik: service }, networks: { platform: { name: "cart" } } } }
    let(:names) { ["aethor-edge"] }
    let(:service) { { image: "traefik:v3", networks: ["platform"] } }

    it "keeps the workspace's network" do
      expect(joined.dig(:services, :traefik, :networks)).to include("platform" => {})
    end

    it "joins the network under the ingress's alias" do
      expect(joined.dig(:services, :traefik, :networks, "aethor-edge")).to eq("aliases" => ["cart-ingress"])
    end

    it "declares the network as external" do
      expect(joined.dig(:networks, "aethor-edge")).to eq("name" => "aethor-edge", "external" => true)
    end

    context "with networks as a mapping" do
      let(:service) { { "networks" => { "platform" => { "aliases" => ["proxy"] } } } }

      it "keeps what it said" do
        expect(joined.dig(:services, :traefik, "networks", "platform")).to eq("aliases" => ["proxy"])
      end
    end

    context "without networks on the service" do
      let(:service) { { image: "traefik:v3" } }

      it "attaches only the joined network" do
        expect(joined.dig(:services, :traefik, :networks).keys).to eq(["aethor-edge"])
      end
    end

    context "without names" do
      let(:names) { [] }

      it "leaves the compose alone" do
        expect(joined.dig(:services, :traefik, :networks)).to eq(["platform"])
      end
    end
  end
end
