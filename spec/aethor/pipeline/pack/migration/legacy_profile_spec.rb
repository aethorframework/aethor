# frozen_string_literal: true

require "aethor/pipeline/pack/migration"

RSpec.describe Aethor::Pipeline::Pack::Migration::LegacyProfile do
  subject(:profile) { described_class.new(body:) }

  let(:body) do
    {
      "database" => { "module" => "postgres", "version" => "18.6", "memory" => "512Mi", "provider" => "other" },
      "ingress" => { "module" => "traefik", "version" => "3.7" },
      "observability" => { "metrics" => { "module" => "prometheus" } },
    }
  end

  describe "#capabilities" do
    it "leaves out the host's ingress and TLS" do
      expect(profile.capabilities.keys).to eq(%w[database observability])
    end

    it "moves the sizing under resources" do
      expect(profile.capabilities.dig("database", "resources")).to eq("memory" => "512Mi")
    end

    it "adds the contract when asked" do
      expect(profile.contract_capabilities.dig("database", "contract"))
        .to eq("engine" => "postgresql", "version" => "18")
    end
  end

  describe "#dropped" do
    it "names the keys the contract has no place for" do
      expect(profile.dropped).to eq(%w[database.provider])
    end
  end

  describe ".contract" do
    it "takes the module as the engine of an adapter that names none" do
      expect(described_class.contract("redis", "8.8")).to eq("engine" => "redis", "version" => "8")
    end
  end
end
