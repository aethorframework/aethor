# frozen_string_literal: true

require "aethor/adapters/capabilities/ingress/traefik"

RSpec.describe Aethor::Adapters::Capabilities::Ingress::Traefik do
  it_behaves_like "an ingress adapter"

  describe ".ingress_id" do
    it "serves the traefik ingress" do
      expect(described_class.ingress_id).to eq("traefik")
    end
  end

  describe ".route_labels" do
    subject(:labels) { described_class.route_labels(name: "billing", host: "billing.test", port: 3000) }

    it "enables Traefik for the service" do
      expect(labels).to include("traefik.enable" => "true")
    end

    it "routes the host to the service" do
      expect(labels).to include("traefik.http.routers.billing.rule" => "Host(`billing.test`)")
    end

    it "serves it over HTTPS on the websecure entrypoint" do
      expect(labels).to include(
        "traefik.http.routers.billing.entrypoints" => "websecure",
        "traefik.http.routers.billing.tls" => "true",
      )
    end

    it "sends traffic to the service port as a string" do
      expect(labels).to include("traefik.http.services.billing.loadbalancer.server.port" => "3000")
    end
  end

  describe ".dashboard_labels" do
    subject(:labels) { described_class.dashboard_labels(host: "traefik.test") }

    it "routes the host to the dashboard router" do
      expect(labels).to include("traefik.http.routers.dashboard.rule" => "Host(`traefik.test`)")
    end

    it "points the router at the internal API service" do
      expect(labels).to include("traefik.http.routers.dashboard.service" => "api@internal")
    end

    it "defines no load-balancer port" do
      expect(labels.keys).not_to include(a_string_matching(/loadbalancer/))
    end
  end

  describe ".use_docker_socket" do
    let(:service) { { volumes: %w[/var/run/docker.sock:/var/run/docker.sock:ro ./certs:/certs:ro] } }

    it "points the socket mount at the socket of the Docker context" do
      described_class.use_docker_socket(service, "/home/me/.docker/run/docker.sock")
      expect(service[:volumes]).to eq(%w[/home/me/.docker/run/docker.sock:/var/run/docker.sock:ro ./certs:/certs:ro])
    end

    it "reads volumes under a string key as well" do
      string_keyed = { "volumes" => ["/var/run/docker.sock:/var/run/docker.sock:ro"] }
      described_class.use_docker_socket(string_keyed, "/run/user/1000/docker.sock")
      expect(string_keyed["volumes"]).to eq(["/run/user/1000/docker.sock:/var/run/docker.sock:ro"])
    end

    it "leaves a service with no volumes alone" do
      bare = {}
      described_class.use_docker_socket(bare, "/run/docker.sock")
      expect(bare).to eq({})
    end
  end

  describe ".join_network" do
    let(:service) { { image: "traefik:v3", "command" => %w[--providers.docker=true --providers.docker.network=old] } }

    before do
      described_class.join_network(service, "acme")
    end

    it "points the Docker provider at the network" do
      expect(service[:command]).to include("--providers.docker.network=acme")
    end

    it "keeps the provider to the containers of the workspace's Compose project" do
      expect(service[:command]).to include("--providers.docker.constraints=Label(`com.docker.compose.project`,`acme`)")
    end

    it "keeps one constraint when fitted again" do
      described_class.join_network(service, "acme")
      expect(service[:command].grep(/constraints/).size).to eq(1)
    end

    it "keeps one command key" do
      expect(service).not_to have_key("command")
    end

    it "leaves a service with no command alone" do
      bare = { image: "traefik:v3" }
      described_class.join_network(bare, "acme")
      expect(bare).to eq(image: "traefik:v3")
    end
  end

  describe ".tcp_route" do
    let(:ingress) { { "command" => [] } }
    let(:target) { {} }

    it "routes the port of the ingress to the target" do
      described_class.tcp_route(ingress, target, Data.define(:name, :port).new(name: "postgres", port: 5432))
      expect(ingress[:command]).to eq(["--entrypoints.postgres.address=:5432"])
    end
  end

  describe ".certificate_config" do
    it "serves the certificate mounted at /certs" do
      expect(described_class.certificate_config)
        .to eq("tls" => { "certificates" => [{ "certFile" => "/certs/tls.pem", "keyFile" => "/certs/tls-key.pem" }] })
    end
  end

  describe "::IMAGE" do
    it "is the image of the ingress module" do
      compose = YAML.safe_load_file(File.expand_path("../../../../../compose/traefik.compose.yml", __dir__))
      expect(described_class::IMAGE).to eq(compose.dig("services", "traefik", "image"))
    end
  end

  describe ".edge_service" do
    subject(:service) { described_class.edge_service(mounts) }

    let(:mounts) { Aethor::Adapters::Capabilities::Ingress::Edge::Mounts.new(certs_dir: "/data/edge/certs") }

    it "runs the ingress image" do
      expect(service["image"]).to eq(described_class::IMAGE)
    end
  end

  describe ".edge_protocols" do
    it "routes postgres by name" do
      expect(described_class.edge_protocols).to eq(["postgres"])
    end
  end

  describe ".edge_config" do
    subject(:config) { described_class.edge_config(routes) }

    let(:routes) do
      Aethor::Adapters::Capabilities::Ingress::Edge::Routes.new(
        terminated: ["console.aethor.localhost"],
        terminated_address: "host.docker.internal:4555",
      )
    end

    it "serves the certificate for the terminated hosts" do
      expect(config.dig("tls", "certificates"))
        .to eq(described_class.certificate_config.dig("tls", "certificates"))
    end
  end
end
