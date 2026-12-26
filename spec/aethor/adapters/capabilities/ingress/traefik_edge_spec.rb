# frozen_string_literal: true

require "aethor/adapters/capabilities/ingress/traefik"

RSpec.describe Aethor::Adapters::Capabilities::Ingress::TraefikEdge do
  let(:edge) { Aethor::Adapters::Capabilities::Ingress::Edge }

  describe ".service" do
    subject(:service) { described_class.service(mounts, image: "traefik:v3") }

    let(:mounts) { edge::Mounts.new(certs_dir: "/data/edge/certs") }

    it "owns the host's ports 80 and 443" do
      expect(service["ports"]).to eq(%w[80:80 443:443])
    end

    it "mounts its files at /certs" do
      expect(service["volumes"]).to eq(["/data/edge/certs:/certs:ro"])
    end

    it "reads its routes from the mounted files" do
      expect(service["command"]).to include("--providers.file.directory=/certs/dynamic")
    end

    it "redirects port 80 to 443" do
      expect(service["command"]).to include("--entrypoints.web.http.redirections.entrypoint.to=websecure")
    end

    it "adds no extra hosts by default" do
      expect(service).not_to have_key("extra_hosts")
    end

    it "has no entrypoint by name by default" do
      expect(service["command"].grep(/postgres/)).to eq([])
    end

    context "with a Postgres listener" do
      let(:mounts) { edge::Mounts.new(certs_dir: "/data/edge/certs", listeners: { "postgres" => 15_432 }) }

      it "listens for Postgres on its port" do
        expect(service["command"]).to include("--entrypoints.postgres.address=:5432")
      end

      it "publishes it on the host's port" do
        expect(service["ports"]).to eq(%w[80:80 443:443 15432:5432])
      end
    end

    context "with a listener for a protocol it does not route" do
      let(:mounts) { edge::Mounts.new(certs_dir: "/data/edge/certs", listeners: { "mysql" => 3306 }) }

      it "raises" do
        expect { service }.to raise_error(ArgumentError, "the Traefik edge does not route mysql by name")
      end
    end

    context "with extra hosts" do
      let(:mounts) do
        edge::Mounts.new(certs_dir: "/data/edge/certs", extra_hosts: ["host.docker.internal:host-gateway"])
      end

      it "adds them" do
        expect(service["extra_hosts"]).to eq(["host.docker.internal:host-gateway"])
      end
    end
  end

  describe ".config" do
    subject(:config) { described_class.config(routes, certificates) }

    let(:certificates) { { "tls" => { "certificates" => [{ "certFile" => "/certs/tls.pem" }] } } }
    let(:routers) { config.dig("tcp", "routers") }
    let(:routes) { edge::Routes.new(passthrough: { "cart.localhost" => "cart-ingress:443" }) }

    it "passes the domain and its subdomains through" do
      expect(routers.dig("workspace-cart-localhost", "rule"))
        .to eq('HostSNI(`cart.localhost`) || HostSNIRegexp(`^.+\.cart\.localhost$`)')
    end

    it "leaves the domain's TLS to its ingress" do
      expect(routers.dig("workspace-cart-localhost", "tls")).to eq("passthrough" => true)
    end

    it "sends the domain to its ingress" do
      expect(config.dig("tcp", "services", "workspace-cart-localhost", "loadBalancer", "servers"))
        .to eq([{ "address" => "cart-ingress:443" }])
    end

    it "serves no certificate while it terminates nothing" do
      expect(config).not_to have_key("tls")
    end

    context "with terminated hosts" do
      let(:routes) do
        edge::Routes.new(
          passthrough: { "cart.localhost" => "cart-ingress:443" },
          terminated: %w[console.aethor.localhost console.cart.localhost],
          terminated_address: "host.docker.internal:4555",
        )
      end

      it "terminates TLS for those hosts" do
        expect(routers.dig("edge-terminated", "rule"))
          .to eq("HostSNI(`console.aethor.localhost`) || HostSNI(`console.cart.localhost`)")
      end

      it "ranks them above the passthrough" do
        expect(routers.dig("edge-terminated", "priority")).to be > routers.dig("workspace-cart-localhost", "priority")
      end

      it "offers only HTTP/1.1 for them" do
        expect(config.dig("tls", "options", "edge-terminated")).to eq("alpnProtocols" => ["http/1.1"])
      end

      it "sends them to the given address" do
        expect(config.dig("tcp", "services", "edge-terminated", "loadBalancer", "servers"))
          .to eq([{ "address" => "host.docker.internal:4555" }])
      end

      it "serves the certificate" do
        expect(config.dig("tls", "certificates")).to eq([{ "certFile" => "/certs/tls.pem" }])
      end
    end

    context "with Postgres hosts" do
      let(:router) { routers["postgres-postgres-cart-localhost"] }

      let(:routes) do
        edge::Routes.new(by_name: { "postgres" => { "postgres.cart.localhost" => "cart-ingress:5432" } })
      end

      it "routes the host by SNI on the Postgres entrypoint" do
        expect(router).to include("rule" => "HostSNI(`postgres.cart.localhost`)", "entryPoints" => ["postgres"])
      end

      it "terminates TLS with Postgres' options" do
        expect(router["tls"]).to eq("options" => "edge-postgres")
      end

      it "offers the postgresql ALPN protocol" do
        expect(config.dig("tls", "options", "edge-postgres")).to eq("alpnProtocols" => ["postgresql"])
      end

      it "serves the certificate" do
        expect(config.dig("tls", "certificates")).to eq([{ "certFile" => "/certs/tls.pem" }])
      end

      it "sends the host to its address" do
        expect(config.dig("tcp", "services", "postgres-postgres-cart-localhost", "loadBalancer", "servers"))
          .to eq([{ "address" => "cart-ingress:5432" }])
      end

      it "offers no HTTP options while it terminates no host" do
        expect(config.dig("tls", "options")).not_to have_key("edge-terminated")
      end
    end

    context "with hosts of a protocol it does not route" do
      let(:routes) { edge::Routes.new(by_name: { "mysql" => { "mysql.cart.localhost" => "cart-ingress:3306" } }) }

      it "raises" do
        expect { config }.to raise_error(ArgumentError, "the Traefik edge does not route mysql by name")
      end
    end
  end
end
