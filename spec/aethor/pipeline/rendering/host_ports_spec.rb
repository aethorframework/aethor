# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Rendering::HostPorts do
  describe ".apply" do
    subject(:services) { described_class.apply(merged)[:services] }

    let(:merged) do
      {
        services: {
          traefik: { image: "traefik:v3", ports: %w[80:80 443:443] },
          postgres: { "image" => "postgres", "ports" => ["5433:5432"] },
          redis: { image: "redis" },
        },
      }
    end

    context "with the host_ports policy on" do
      it "keeps the published ports" do
        expect(services.dig(:traefik, :ports)).to eq(%w[80:80 443:443])
      end
    end

    context "with the host_ports policy off" do
      before do
        defaults = Aethor::Extensions::Policies::DEFAULTS
        allow(Aethor::Extensions).to receive(:policy) { |name| name != :host_ports && defaults.fetch(name) }
      end

      it "removes every published port" do
        expect(services.values.map { |service| service[:ports] || service["ports"] }).to eq([nil, nil, nil])
      end

      it "keeps the rest of each service" do
        expect(services[:traefik]).to eq(image: "traefik:v3")
      end
    end
  end
end
