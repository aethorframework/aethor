# frozen_string_literal: true

require "aethor/pipeline/graph/service_endpoints"

RSpec.describe Aethor::Pipeline::Graph::ServiceEndpoints do
  describe ".host" do
    let(:network) { Struct.new(:domain).new("sample.localhost") }
    let(:definition) { Struct.new(:network).new(network) }

    it "puts a module under the domain" do
      expect(described_class.host(definition, "mailpit")).to eq("mailpit.sample.localhost")
    end

    it "puts the gateway at its subdomain" do
      expect(described_class.host(definition, "traefik-gateway")).to eq("api.sample.localhost")
    end

    context "without a domain" do
      let(:network) { nil }

      it "is the module's name" do
        expect(described_class.host(definition, "mailpit")).to eq("mailpit")
      end
    end
  end

  describe ".subdomain" do
    it "is the module's name by default" do
      expect(described_class.subdomain("mailpit")).to eq("mailpit")
    end

    it "is the name of an unknown module" do
      expect(described_class.subdomain("custom")).to eq("custom")
    end
  end
end
