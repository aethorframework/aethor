# frozen_string_literal: true

require "aethor/pipeline/pack/workspace/capabilities_schema"

RSpec.describe Aethor::Pipeline::Pack::Workspace::CapabilitiesSchema do
  let(:database) do
    { "contract" => { "engine" => "postgresql", "version" => "18" }, "module" => "postgres", "version" => "18.6" }
  end

  describe ".errors" do
    it "accepts a capability within its contract" do
      expect(described_class.errors("database" => database)).to eq([])
    end

    it "refuses a version outside the contract's major, naming both" do
      expect(described_class.errors("database" => database.merge("version" => "17.2")))
        .to eq(["capabilities.database.version 17.2 is outside the contract's major 18"])
    end

    it "reads the facets of a kind" do
      expect(described_class.errors("observability" => { "metrics" => { "module" => 1 } }))
        .to eq(["capabilities.observability.metrics.module must be a string"])
    end

    it "refuses an unknown key" do
      expect(described_class.errors("database" => database.merge("replicas" => 2)))
        .to eq(["capabilities.database.replicas is not a key of capabilities.database"])
    end

    it "refuses an unknown resource" do
      expect(described_class.errors("database" => database.merge("resources" => { "disk" => "1Gi" })))
        .to eq(["capabilities.database.resources.disk is not a key of capabilities.database.resources"])
    end

    it "refuses a capabilities section that is not a mapping" do
      expect(described_class.errors([])).to eq(["capabilities must be a mapping"])
    end
  end
end
