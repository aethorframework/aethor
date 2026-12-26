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

  describe ".render" do
    let(:services) { described_class.render(compose, plan)[:services] }

    let(:compose) do
      {
        services: {
          traefik: {
            command: %w[--providers.docker.network=platform],
            volumes: ["/var/run/docker.sock:/var/run/docker.sock:ro"],
          },
          cart: {},
          postgres: {},
        },
      }
    end

    let(:plan) do
      networking = Aethor::Pipeline::Networking
      networking::IngressPlan.for(
        "traefik",
        namespace: "acme",
        socket: "/run/docker.sock",
        routes: [networking::IngressPlan::Route.new(service_key: :cart, host: "cart.acme.test", port: 3000)],
        dashboard_host: "traefik.acme.test",
        tcp_routes: [networking::IngressTcp::Route.new(name: "postgres", port: 5432)],
      )
    end

    it "routes each service's host to its port" do
      expect(services.dig(:cart, :labels)).to include("traefik.http.routers.cart.rule" => "Host(`cart.acme.test`)")
    end

    it "serves the dashboard on the ingress" do
      expect(services.dig(:traefik, :labels))
        .to include("traefik.http.routers.dashboard.rule" => "Host(`traefik.acme.test`)")
    end

    it "watches the workspace's network" do
      expect(services.dig(:traefik, :command)).to include("--providers.docker.network=acme")
    end

    it "mounts the runtime's socket" do
      expect(services.dig(:traefik, :volumes)).to eq(["/run/docker.sock:/var/run/docker.sock:ro"])
    end

    it "routes the TCP modules on their port" do
      expect(services.dig(:traefik, :command)).to include("--entrypoints.postgres.address=:5432")
    end

    it "leaves a route to a service the document lacks" do
      route = Aethor::Pipeline::Networking::IngressPlan::Route.new(service_key: :pay, host: "x", port: 1)
      plan = Aethor::Pipeline::Networking::IngressPlan.for("traefik", routes: [route])
      expect(described_class.render(compose, plan)[:services].keys).to eq(%i[traefik cart postgres])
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
