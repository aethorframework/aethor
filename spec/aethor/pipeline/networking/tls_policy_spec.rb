# frozen_string_literal: true

require "aethor/pipeline/networking/tls_policy"

RSpec.describe Aethor::Pipeline::Networking::TlsPolicy do
  subject(:policy) do
    described_class.new(
      implementation: :mkcert,
      domain: "shop.localhost",
      cert_file: Pathname("/c/tls.pem"),
      key_file: Pathname("/c/tls-key.pem"),
      dynamic_tls_file: Pathname("/c/dynamic/tls.yml"),
      hosts:,
    )
  end

  let(:hosts) { %w[traefik.shop.localhost cart.shop.localhost cart.shop.localhost] }

  describe "#certificate_names" do
    it "names the domain, then each host the ingress routes once, in order" do
      expect(policy.certificate_names).to eq(%w[shop.localhost cart.shop.localhost traefik.shop.localhost])
    end

    it "covers no other host of the domain" do
      expect(policy.certificate_names).not_to include("*.shop.localhost")
    end

    context "without a host the ingress routes" do
      let(:hosts) { [] }

      it "covers every host of the domain" do
        expect(policy.certificate_names).to eq(%w[*.shop.localhost shop.localhost])
      end
    end

    context "with the domain among the hosts" do
      let(:hosts) { %w[shop.localhost cart.shop.localhost] }

      it "names it once" do
        expect(policy.certificate_names).to eq(%w[shop.localhost cart.shop.localhost])
      end
    end
  end

  describe ".from_graph" do
    let(:network) { Struct.new(:domain, :ingress).new("shop.localhost", "traefik") }
    let(:secret) { Struct.new(:implementation).new("mkcert") }
    let(:nodes) { { "secret:tls" => secret, "network:platform" => network } }
    let(:graph) { instance_double(Aethor::Pipeline::Graph::Graph) }

    before do
      allow(graph).to receive(:node) do |id|
        (payload = nodes[id]) && instance_double(Aethor::Pipeline::Graph::Node, payload:)
      end
      schema = Aethor::Pipeline::Networking::Schema
      allow(schema).to receive_messages(
        cert_file: Pathname("/c/tls.pem"),
        key_file: Pathname("/c/k.pem"),
        dynamic_tls_file: Pathname("/c/d.yml"),
      )
    end

    it "keeps the hosts it is given" do
      expect(described_class.from_graph(graph, hosts: %w[cart.shop.localhost]).hosts).to eq(%w[cart.shop.localhost])
    end

    it "is nothing without a TLS secret in the graph" do
      nodes.delete("secret:tls")
      expect(described_class.from_graph(graph)).to be_nil
    end
  end
end
