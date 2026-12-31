# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Networking::Engine do
  let(:networking) { Aethor::Pipeline::Networking }
  let(:graph) { instance_double(Aethor::Pipeline::Graph::Graph) }

  describe ".validate" do
    before do
      allow(networking::Validator).to receive(:validate).with(graph).and_return(errors)
    end

    context "without validation errors" do
      let(:errors) { [] }

      it "returns nothing" do
        expect(described_class.validate(graph)).to be_nil
      end
    end

    context "with validation errors" do
      let(:errors) { ["port clash"] }

      it "raises a NetworkingError carrying the messages" do
        expect { described_class.validate(graph) }.to raise_error(networking::NetworkingError, "port clash")
      end
    end
  end

  describe ".provision_tls" do
    before do
      allow(networking::TlsPolicy).to receive(:from_graph).and_return(policy)
    end

    context "without a TLS policy in the graph" do
      let(:policy) { nil }

      it "returns false" do
        expect(described_class.provision_tls(graph)).to be(false)
      end
    end

    context "with a TLS policy in the graph" do
      let(:policy) { :policy }

      before do
        allow(networking::TlsProvisioner).to receive(:provision).and_return(true)
      end

      it "returns the provisioner result" do
        expect(described_class.provision_tls(graph)).to be(true)
      end

      it "names the hosts the ingress routes in the policy" do
        described_class.provision_tls(graph, hosts: %w[cart.sample.localhost])
        expect(networking::TlsPolicy).to have_received(:from_graph).with(graph, hosts: %w[cart.sample.localhost])
      end

      it "passes the policy and the requested mode to the provisioner" do
        described_class.provision_tls(graph, tls: networking::TlsMode::TRUST)
        expect(networking::TlsProvisioner)
          .to have_received(:provision)
          .with(policy, tls: networking::TlsMode::TRUST)
      end
    end
  end

  describe ".fit_ingress" do
    let(:graph) do
      instance_double(
        Aethor::Pipeline::Graph::Graph,
        node: instance_double(Aethor::Pipeline::Graph::Node, payload: :network),
      )
    end

    it "fits the ingress service of the compose to the host with the platform network" do
      host = instance_double(networking::IngressHost, fit: :fitted)
      expect(described_class.fit_ingress(compose: {}, graph:, host:)).to eq(:fitted)
    end
  end

  describe ".wire_ingress" do
    let(:compose) { { "services" => {} } }
    let(:network) { :network_payload }
    let(:platform_node) { instance_double(Aethor::Pipeline::Graph::Node, payload: network) }

    before do
      allow(graph).to receive(:node).with("network:platform").and_return(platform_node)
      allow(networking::ServiceDiscovery).to receive(:endpoints).and_return(:endpoints)
      allow(networking::IngressWiring).to receive(:apply).and_return(:wired)
    end

    it "returns the wired compose" do
      expect(described_class.wire_ingress(compose:, graph:, registry: :registry)).to eq(:wired)
    end

    it "discovers endpoints with the given registry" do
      described_class.wire_ingress(compose:, graph:, registry: :registry)
      expect(networking::ServiceDiscovery).to have_received(:endpoints).with(graph:, registry: :registry)
    end

    it "applies the endpoints and the platform network to the compose" do
      described_class.wire_ingress(compose:, graph:, registry: :registry)
      expect(networking::IngressWiring).to have_received(:apply).with(compose, endpoints: :endpoints, network:)
    end

    it "loads the module registry when none is given" do
      allow(Aethor::Pipeline::Modules::Registry).to receive(:load).and_return(:loaded)
      described_class.wire_ingress(compose:, graph:)
      expect(networking::ServiceDiscovery).to have_received(:endpoints).with(graph:, registry: :loaded)
    end
  end
end
