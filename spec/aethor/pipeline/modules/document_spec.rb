# frozen_string_literal: true

require "aethor/pipeline/modules/document"

RSpec.describe Aethor::Pipeline::Modules::Document do
  subject(:document) { described_class.new(identity:, manifest:) }

  let(:health) { described_class::Health.new(type: "http", test: "/ping") }

  let(:identity) do
    described_class::Identity.new(
      api_version: "aethorframework.org/v1alpha1",
      metadata: described_class::Metadata.new(name: "tool", version: nil, description: "A tool."),
      root_path: Pathname("/modules/tool"),
    )
  end

  let(:manifest) do
    described_class::Manifest.new(
      capabilities: described_class::Capabilities.new(provides: %w[tool]),
      dependencies: described_class::Dependencies.new(modules: [], capabilities: []),
      assets: described_class::Assets.new(compose: "compose/tool.compose.yml"),
      health:,
    )
  end

  describe "::Health#probe" do
    it "says the route a check over HTTP asks" do
      expect(health.probe).to eq("GET /ping")
    end

    it "says the command a check of the container runs" do
      expect(described_class::Health.new(type: "compose", test: "pg_isready").probe).to eq("pg_isready")
    end
  end

  describe "#health_probe" do
    it "is what its health check asks" do
      expect(document.health_probe).to eq("GET /ping")
    end

    context "when the module declares no health check" do
      let(:health) { nil }

      it "asks nothing" do
        expect(document.health_probe).to be_nil
      end
    end
  end
end
