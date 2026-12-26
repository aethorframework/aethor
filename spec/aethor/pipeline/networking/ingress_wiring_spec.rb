# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Networking::IngressWiring do
  subject(:services) { described_class.apply(compose, endpoints:, network:)[:services] }

  let(:ingress) { "traefik" }

  let(:network) do
    Aethor::Pipeline::Graph::Graph::NetworkPayload.new(domain: "sample.localhost", ingress:, dns: "docker")
  end

  let(:endpoints) do
    [
      Aethor::Pipeline::Networking::Endpoint.new(
        module_name: "prometheus",
        host: "prometheus.sample.localhost",
        port: 9090,
        scheme: "https",
      ),
    ]
  end

  let(:compose) do
    {
      services: {
        traefik: { image: "traefik:v3.7" },
        prometheus: { image: "prom/prometheus:v3.16.0", labels: { "custom" => "kept" } },
        cart: { image: "cart:dev", **described_class.route(host: "cart.sample.localhost", port: 3000) },
      },
    }
  end

  it "routes a declared route with the ingress adapter" do
    expect(services[:cart][:labels]).to include("traefik.http.routers.cart.rule" => "Host(`cart.sample.localhost`)")
  end

  it "removes the route declaration" do
    expect(services[:cart]).not_to have_key(described_class::ROUTE_KEY)
  end

  it "routes a discovered module" do
    expect(services[:prometheus][:labels])
      .to include("traefik.http.services.prometheus.loadbalancer.server.port" => "9090")
  end

  it "keeps the labels a service already had" do
    expect(services[:prometheus][:labels]).to include("custom" => "kept")
  end

  it "serves the ingress dashboard at the ingress host" do
    expect(services[:traefik][:labels])
      .to include("traefik.http.routers.dashboard.rule" => "Host(`traefik.sample.localhost`)")
  end

  context "with an ingress an extension adapts" do
    let(:ingress) { "fake" }

    let(:compose) do
      { services: { fake: {}, cart: described_class.route(host: "cart.sample.localhost", port: 3000) } }
    end

    let(:adapter) do
      Class.new do
        class << self
          def ingress_id = "fake"

          # An ingress configured another way: it writes the plan's routes where it reads them.
          def render(compose, plan)
            plan.routes.each do |route|
              service_key = route.service_key
              service = compose[:services][service_key]
              service[:labels] = { "fake.#{service_key}" => "#{route.host}:#{route.port}" } if service
            end
            compose
          end
        end
      end
    end

    before do
      Aethor::Extensions.register("fake") { |extension| extension.adapters(:ingress, adapter) }
    end

    around do |example|
      CommunitySpecHelpers::ExtensionsReset.new.call { example.run }
    end

    it "uses that adapter" do
      expect(services[:cart][:labels]).to eq("fake.cart" => "cart.sample.localhost:3000")
    end

    it "adds no dashboard when the adapter has none" do
      expect(services[:fake]).not_to have_key(:labels)
    end
  end

  context "with an ingress nothing adapts" do
    let(:ingress) { "unknown" }

    it "says so" do
      expect { services }
        .to raise_error(Aethor::Pipeline::Networking::NetworkingError, /no ingress adapter serves unknown/)
    end
  end
end
