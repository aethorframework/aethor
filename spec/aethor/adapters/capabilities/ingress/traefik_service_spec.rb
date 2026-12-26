# frozen_string_literal: true

require "aethor/adapters/capabilities/ingress/traefik_service"

RSpec.describe Aethor::Adapters::Capabilities::Ingress::TraefikService do
  describe ".join_network" do
    let(:service) do
      { "command" => %w[--providers.docker.network=platform --providers.docker.constraints=Label(`a`,`b`)] }
    end

    before do
      described_class.join_network(service, "cart")
    end

    it "points the provider at the workspace's network" do
      expect(service[:command].first).to eq("--providers.docker.network=cart")
    end

    it "replaces any constraint with the workspace's project" do
      expect(service[:command].grep(/constraints/))
        .to eq(["--providers.docker.constraints=Label(`com.docker.compose.project`,`cart`)"])
    end
  end

  describe ".use_docker_socket" do
    let(:service) { { "volumes" => %w[/var/run/docker.sock:/var/run/docker.sock:ro ./certs:/certs:ro] } }

    before do
      described_class.use_docker_socket(service, "/home/me/.docker/run/docker.sock")
    end

    it "mounts the context's socket" do
      expect(service["volumes"].first).to eq("/home/me/.docker/run/docker.sock:/var/run/docker.sock:ro")
    end

    it "leaves the other mounts alone" do
      expect(service["volumes"].last).to eq("./certs:/certs:ro")
    end
  end

  describe ".tcp_route" do
    let(:ingress) { { "command" => %w[--providers.docker=true] } }
    let(:target) { { labels: { "app" => "db" } } }
    let(:route) { Data.define(:name, :port).new(name: "postgres", port: 5432) }

    before do
      described_class.tcp_route(ingress, target, route)
    end

    it "gives the ingress an entrypoint on the port" do
      expect(ingress[:command]).to eq(%w[--providers.docker=true --entrypoints.postgres.address=:5432])
    end

    it "adds the entrypoint once when routed again" do
      described_class.tcp_route(ingress, target, route)
      expect(ingress[:command].grep(/entrypoints/).size).to eq(1)
    end

    it "routes every connection on it to the target" do
      expect(target[:labels]).to include(
        "traefik.tcp.routers.postgres.rule" => "HostSNI(`*`)",
        "traefik.tcp.routers.postgres.entrypoints" => "postgres",
        "traefik.tcp.routers.postgres.service" => "postgres",
      )
    end

    it "sends them to the target's port" do
      expect(target[:labels]).to include("traefik.tcp.services.postgres.loadbalancer.server.port" => "5432")
    end

    it "keeps the target's labels" do
      expect(target[:labels]).to include("app" => "db", "traefik.enable" => "true")
    end
  end
end
