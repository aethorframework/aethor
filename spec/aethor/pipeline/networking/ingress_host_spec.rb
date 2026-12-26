# frozen_string_literal: true

require "aethor/pipeline/networking/ingress_host"

RSpec.describe Aethor::Pipeline::Networking::IngressHost do
  subject(:host) { described_class.new(namespace: "acme", docker_socket: "/run/docker.sock") }

  let(:network) do
    Aethor::Pipeline::Graph::Graph::NetworkPayload.new(domain: "acme.test", ingress: "traefik", dns: "docker")
  end

  let(:compose) do
    {
      services: {
        traefik: {
          volumes: ["/var/run/docker.sock:/var/run/docker.sock:ro"],
          "command" => ["--providers.docker.network=platform"],
        },
      },
    }
  end

  it "fits the ingress service to the namespace" do
    expect(host.fit(compose, network)[:services][:traefik][:command]).to include("--providers.docker.network=acme")
  end

  it "fits the ingress service to the Docker socket" do
    expect(host.fit(compose, network)[:services][:traefik][:volumes])
      .to eq(["/run/docker.sock:/var/run/docker.sock:ro"])
  end

  it "knows nothing of this machine by default" do
    expect(described_class.new.fit(compose, network)[:services][:traefik]["command"])
      .to eq(["--providers.docker.network=platform"])
  end

  it "leaves a compose with no ingress service alone" do
    expect(host.fit({ services: {} }, network)).to eq(services: {})
  end

  it "leaves a compose alone when the network has no ingress" do
    quiet = Aethor::Pipeline::Graph::Graph::NetworkPayload.new(domain: "acme.test", ingress: nil, dns: "docker")
    expect(host.fit(compose, quiet)).to eq(compose)
  end

  context "with networks to join" do
    subject(:host) { described_class.new(namespace: "acme", networks: ["aethor-edge"]) }

    it "joins them under the ingress's alias" do
      expect(host.fit(compose, network).dig(:services, :traefik, :networks, "aethor-edge"))
        .to eq("aliases" => ["acme-ingress"])
    end
  end

  context "with networks but no namespace" do
    subject(:host) { described_class.new(networks: ["aethor-edge"]) }

    it "joins none" do
      expect(host.fit(compose, network)).not_to have_key(:networks)
    end
  end

  context "with an ingress that has no hooks" do
    before do
      allow(Aethor::Pipeline::Networking::IngressAdapters).to receive(:fetch).and_return(Class.new)
    end

    it "leaves the service as it is" do
      expect(host.fit(compose, network)[:services][:traefik]["command"]).to eq(["--providers.docker.network=platform"])
    end
  end
end
