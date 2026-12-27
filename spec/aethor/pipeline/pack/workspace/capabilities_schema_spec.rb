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

    it "refuses a kind neither aethor nor an installed extension has" do
      expect(described_class.errors("docs" => { "renderer" => "scalar" }))
        .to eq(["capabilities.docs is not a capability of aethor or of an installed extension"])
    end

    context "with a kind an extension adds" do
      let(:contract) do
        Data.define(:problem) { def errors(value) = value["renderer"].is_a?(String) ? [] : [problem] }
          .new(problem: "renderer must be a string")
      end

      before do
        Aethor::Extensions.register("docs") { |extension| extension.capability_kind(:docs, contract) }
      end

      around do |example|
        CommunitySpecHelpers::ExtensionsReset.new.call { example.run }
      end

      it "accepts what its contract accepts" do
        expect(described_class.errors("docs" => { "renderer" => "scalar" })).to eq([])
      end

      it "reports what its contract finds, under the capability's path" do
        expect(described_class.errors("docs" => { "renderer" => 1 }))
          .to eq(["capabilities.docs.renderer must be a string"])
      end

      it "refuses a second extension that adds it" do
        expect { Aethor::Extensions.register("other") { |extension| extension.capability_kind(:docs, contract) } }
          .to raise_error(Aethor::Extensions::Error, /capability docs is already registered/)
      end
    end
  end
end
