# frozen_string_literal: true

require "aethor/pipeline/pack/variants"

RSpec.describe Aethor::Pipeline::Pack::Variants do
  include TmpRoot

  include_context "with a contract pack"

  describe ".resolve" do
    let(:base) do
      { "database" => { "module" => "postgres", "version" => "18.6" }, "cache" => { "module" => "redis" } }
    end

    it "inherits what the variant does not name" do
      expect(described_class.resolve(base, {})).to eq(base)
    end

    it "resolves a map it names key by key" do
      expect(described_class.resolve(base, "database" => { "version" => "18.7" }).fetch("database"))
        .to eq("module" => "postgres", "version" => "18.7")
    end

    it "removes a key set to false" do
      expect(described_class.resolve(base, "cache" => false).keys).to eq(%w[database])
    end

    it "replaces a value that is not a map" do
      expect(described_class.resolve(base, "cache" => "valkey").fetch("cache")).to eq("valkey")
    end

    it "leaves the base as it was" do
      described_class.resolve(base, "cache" => false)
      expect(base.keys).to eq(%w[database cache])
    end
  end

  describe ".difference" do
    let(:target) { { "database" => { "module" => "postgres", "version" => "18.7" } } }

    let(:base) do
      { "database" => { "module" => "postgres", "version" => "18.6" }, "cache" => { "module" => "redis" } }
    end

    it "names what differs and turns off what is missing" do
      expect(described_class.difference(base, target)).to eq("database" => { "version" => "18.7" }, "cache" => false)
    end

    it "resolves back to the target" do
      expect(described_class.resolve(base, described_class.difference(base, target))).to eq(target)
    end
  end

  describe ".read" do
    context "with variant files" do
      before do
        write_variant("minimal", capabilities: { "cache" => false })
        write_variant("lean")
      end

      it "reads each, by name" do
        expect(described_class.read(root).map(&:name)).to eq(%w[lean minimal])
      end
    end

    context "with a file that does not parse" do
      before do
        write_variant_file("broken", "capabilities: [")
      end

      it "leaves it out" do
        expect(described_class.read(root)).to be_empty
      end
    end

    context "without a profiles directory" do
      it { expect(described_class.read(root)).to be_empty }
    end
  end

  describe ".find" do
    before do
      write_variant("minimal")
    end

    it "finds the variant by name" do
      expect(described_class.find(root, "minimal").label).to eq("profiles/minimal.yml")
    end

    it "finds nothing for another name" do
      expect(described_class.find(root, "default")).to be_nil
    end
  end

  describe Aethor::Pipeline::Pack::Variants::Variant do
    subject(:variant) { described_class.new(name: "lean", raw:) }

    let(:raw) do
      {
        "services" => { "app" => false, "docs" => true },
        "network" => { "domain" => "lean.localhost" },
        "policy" => { "lifecycle" => "ephemeral" },
      }
    end

    it "lists the services it turns off" do
      expect(variant.services_off).to eq(%w[app])
    end

    it "says its domain" do
      expect(variant.domain).to eq("lean.localhost")
    end

    it "says its policy" do
      expect(variant.policy).to eq("lifecycle" => "ephemeral")
    end

    context "when it says nothing" do
      let(:raw) { {} }

      it "changes no capability" do
        expect(variant.capabilities).to eq({})
      end

      it "has no policy" do
        expect(variant.policy).to be_nil
      end
    end
  end
end
