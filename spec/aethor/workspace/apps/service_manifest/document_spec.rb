# frozen_string_literal: true

require "aethor/workspace/apps/service_manifest"

RSpec.describe Aethor::Workspace::Apps::ServiceManifest::Document do
  let(:valid) do
    "apiVersion: aethorframework.org/v1\nkind: Service\nmetadata: { name: orders }\nspec: { runtime: rails }\n"
  end

  describe ".read" do
    it "accepts the minimal manifest" do
      expect(described_class.read(valid)).to have_attributes(errors: [], warnings: [])
    end

    it "keeps the parsed document" do
      expect(described_class.read(valid).document).to include("kind" => "Service")
    end

    it "names the value the schema rejects" do
      expect(described_class.read(valid.sub("orders", "Orders_1")).errors)
        .to contain_exactly(a_string_including("/metadata/name"))
    end

    it "reports a key the schema does not know as a warning, not an error" do
      reading = described_class.read(valid.sub("{ runtime: rails }", "{ runtime: rails, surprise: 1 }"))
      expect([reading.errors, reading.warnings.size]).to eq([[], 1])
    end

    it "rejects a manifest of another API version" do
      expect(described_class.read(valid.sub("v1", "v9")).errors).not_to be_empty
    end
  end
end
