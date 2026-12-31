# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Networking::IngressHosts do
  subject(:hosts) { described_class.of(compose, graph:, registry: :registry) }

  let(:ingress) { "traefik" }

  let(:network) do
    Aethor::Pipeline::Graph::Graph::NetworkPayload.new(domain: "sample.localhost", ingress:, dns: "docker")
  end

  let(:graph) do
    instance_double(
      Aethor::Pipeline::Graph::Graph,
      node: instance_double(Aethor::Pipeline::Graph::Node, payload: network),
    )
  end

  let(:endpoint) do
    Aethor::Pipeline::Networking::Endpoint.new(
      module_name: "prometheus",
      host: "prometheus.sample.localhost",
      port: 9090,
      scheme: "https",
    )
  end

  let(:compose) do
    route = Aethor::Pipeline::Networking::IngressWiring.route(host: "cart.sample.localhost", port: 3000)
    { services: { traefik: { image: "traefik:v3.7" }, cart: { image: "cart:dev", **route } } }
  end

  before do
    allow(Aethor::Pipeline::Networking::ServiceDiscovery).to receive(:endpoints).and_return([endpoint])
  end

  describe ".of" do
    it "names the declared routes, the modules' and the dashboard's" do
      expect(hosts).to eq(%w[cart.sample.localhost prometheus.sample.localhost traefik.sample.localhost])
    end

    it "leaves the route declarations in place for the wiring" do
      hosts
      expect(compose.dig(:services, :cart)).to have_key(Aethor::Pipeline::Networking::IngressWiring::ROUTE_KEY)
    end

    context "with a host both declared and discovered" do
      let(:endpoint) do
        Aethor::Pipeline::Networking::Endpoint.new(
          module_name: "cart",
          host: "cart.sample.localhost",
          port: 3000,
          scheme: "https",
        )
      end

      it "names it once" do
        expect(hosts.count("cart.sample.localhost")).to eq(1)
      end
    end

    context "without an ingress" do
      let(:ingress) { nil }

      it { is_expected.to eq([]) }
    end
  end

  describe ".declared" do
    it "reads a declaration of string keys too" do
      document = { "services" => { "docs" => { "x-aethor-route" => { "host" => "docs.sample.localhost" } } } }
      expect(described_class.declared(document)).to eq(%w[docs.sample.localhost])
    end

    it "leaves out a service that declares no route" do
      expect(described_class.declared({ services: { redis: { image: "redis" } } })).to eq([])
    end
  end
end
