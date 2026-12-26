# frozen_string_literal: true

require "aethor/pipeline/networking/ingress_tcp"

RSpec.describe Aethor::Pipeline::Networking::IngressTcp do
  subject(:ingress_tcp) { described_class.new(kinds: %i[database]) }

  let(:graph) do
    nodes = {
      "network:platform" => network,
      "capability:database" => capability("database", %w[postgres]),
      "capability:cache" => capability("cache", %w[redis]),
      "capability:queue" => capability("queue", %w[custom]),
      "capability:jobs" => capability("jobs", %w[worker]),
      "service:postgres" => service("postgres", nil),
      "service:custom" => service("custom", 7000),
      "service:redis" => service("redis", 6379),
    }
    graph_module::Graph.new(
      metadata: graph_module::Graph::Metadata.new(workspace_name: "cart", platform_name: "local", profile_name: nil),
      nodes:,
      edges: [],
    )
  end

  let(:network) do
    graph_module::Node.new(
      id: "network:platform",
      kind: :network,
      payload: graph_module::Graph::NetworkPayload.new(domain: "cart.test", ingress: "traefik", dns: "docker"),
    )
  end

  let(:compose) do
    {
      services: {
        traefik: { command: ["--providers.docker.network=cart"] },
        postgres: { labels: { "app" => "db" } },
        redis: {},
      },
    }
  end

  def graph_module = Aethor::Pipeline::Graph

  def traefik = compose.dig(:services, :traefik)

  def postgres = compose.dig(:services, :postgres)

  def capability(kind, modules)
    payload = graph_module::Graph::CapabilityPayload.new(
      capability_id: kind,
      version: "1",
      required: true,
      status: "enabled",
      modules:,
    )
    graph_module::Node.new(id: "capability:#{kind}", kind: :capability, payload:)
  end

  def service(name, port)
    payload = graph_module::Graph::ServicePayload.new(module_name: name, host: name, port:, scheme: "tcp")
    graph_module::Node.new(id: "service:#{name}", kind: :service, payload:)
  end

  describe "#routes" do
    it "routes each module of the capabilities on its port" do
      expect(ingress_tcp.routes(graph)).to eq([described_class::Route.new(name: "postgres", port: 5432)])
    end

    it "takes the port of the graph for a module with no adapter" do
      expect(described_class.new(kinds: %i[queue]).routes(graph))
        .to eq([described_class::Route.new(name: "custom", port: 7000)])
    end

    it "skips a module with no port" do
      expect(described_class.new(kinds: %i[jobs]).routes(graph)).to eq([])
    end

    it "routes nothing without kinds" do
      expect(described_class.new.routes(graph)).to eq([])
    end

    it "skips a capability the workspace lacks" do
      expect(described_class.new(kinds: %i[messaging]).routes(graph)).to eq([])
    end

    it "names a module once when two kinds list it" do
      both = described_class.new(kinds: %i[database database])
      expect(both.routes(graph).map(&:name)).to eq(%w[postgres])
    end
  end

  describe "#apply" do
    it "gives the ingress an entrypoint on the module's port" do
      ingress_tcp.apply(compose, graph)
      expect(traefik[:command]).to include("--entrypoints.postgres.address=:5432")
    end

    it "routes the entrypoint to the module" do
      ingress_tcp.apply(compose, graph)
      expect(postgres[:labels]).to include("traefik.tcp.routers.postgres.entrypoints" => "postgres")
    end

    it "keeps the module's labels" do
      ingress_tcp.apply(compose, graph)
      expect(postgres[:labels]).to include("app" => "db")
    end

    it "leaves the modules of other kinds alone" do
      ingress_tcp.apply(compose, graph)
      expect(compose.dig(:services, :redis)).to eq({})
    end

    it "returns the document" do
      expect(ingress_tcp.apply(compose, graph)).to be(compose)
    end

    it "skips a module the document lacks" do
      compose[:services].delete(:postgres)
      ingress_tcp.apply(compose, graph)
      expect(traefik[:command]).to eq(["--providers.docker.network=cart"])
    end

    it "leaves a document with no ingress service alone" do
      expect(ingress_tcp.apply({ services: {} }, graph)).to eq(services: {})
    end

    context "with an ingress that has no hook" do
      before do
        allow(Aethor::Pipeline::Networking::IngressAdapters).to receive(:fetch).and_return(Class.new)
      end

      it "leaves the document as it is" do
        ingress_tcp.apply(compose, graph)
        expect(traefik[:command]).to eq(["--providers.docker.network=cart"])
      end
    end
  end
end
