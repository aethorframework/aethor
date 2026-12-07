# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_architecture"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalArchitecture do
  let(:app) do
    instance_double(
      Aethor::Config::Entries::Repository,
      name: "cart",
      presentation: Aethor::Config::Entries::Repository::Presentation.new(display_name: "Cart", description: "x"),
    )
  end

  let(:graph) do
    described_class.build(architecture_source(modules: %w[traefik postgres redis grafana prometheus consul]))
  end

  let(:services) do
    {
      cart: {
        environment: {
          "DATABASE_URL" => "postgres://db",
          "RAILS_DEVELOPMENT_HOSTS" => ".acme.localhost",
        },
        depends_on: {
          postgres: { condition: "service_healthy" },
          consul: { condition: "service_healthy" },
        },
        Aethor::Pipeline::Networking::IngressWiring::ROUTE_KEY => { host: "cart.acme.localhost", port: 3000 },
      },
    }
  end

  def architecture_source(modules:)
    described_class::Source.new(
      services:,
      apps: [app],
      modules:,
      registry: Aethor::Pipeline::Modules::Registry.load,
    )
  end

  def edge(from, to)
    graph.edges.find { |item| item.pair == [from, to] }
  end

  it "adds one node per app and one per active capability adapter" do
    expect(graph.nodes.map(&:id)).to match_array(%w[app:cart traefik postgres redis grafana prometheus consul])
  end

  it "routes the ingress to every app that declares a route" do
    expect(edge("traefik", "app:cart")&.kind).to eq(:traffic)
  end

  it "joins an app to the adapter its injected variable points at" do
    expect(edge("app:cart", "postgres")&.label).to eq("DATABASE_URL")
  end

  it "joins an app to an adapter its service depends on" do
    expect(edge("app:cart", "consul")&.label).to eq("depends_on")
  end

  it "joins no app to an adapter nothing wires it to" do
    expect(edge("app:cart", "redis")).to be_nil
  end

  it "joins an adapter to the capability its manifest requires" do
    expect(edge("grafana", "prometheus")&.kind).to eq(:requires)
  end

  it "leaves out a route when the ingress is not active" do
    source = architecture_source(modules: %w[postgres])
    expect(described_class.build(source).edges.map(&:kind)).to eq([:uses])
  end

  it "keeps markup out of the JSON the page embeds" do
    expect(graph.to_json_script).not_to include("<")
  end
end
