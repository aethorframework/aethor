# frozen_string_literal: true

require "aethor/pipeline/pack/variant_check"

RSpec.describe Aethor::Pipeline::Pack::VariantCheck do
  include TmpRoot

  include_context "with a contract pack"

  describe ".errors" do
    subject(:errors) { described_class.errors(root) }

    before do
      write_pack
    end

    context "without variants" do
      it { is_expected.to be_empty }
    end

    context "with a variant that resolves over the contract" do
      before do
        write_variant("minimal", capabilities: { "cache" => false }, services: { "app" => false })
      end

      it { is_expected.to be_empty }
    end

    context "with an envelope that is not a profile's" do
      let(:expected) do
        [
          "profiles/lean.yml: apiVersion must be aethorframework.org/v1alpha1",
          "profiles/lean.yml: kind must be Profile",
          "profiles/lean.yml: metadata.name must be lean, the file's name",
        ]
      end

      before do
        write_variant_file("lean", YAML.dump("kind" => "Configuration", "metadata" => { "name" => "other" }))
      end

      it { is_expected.to eq(expected) }
    end

    context "with a variant named default" do
      before do
        write_variant("default")
      end

      it { is_expected.to contain_exactly(start_with("profiles/default.yml: default is the profile of workspace.yml")) }
    end

    context "with a version outside the contract's major" do
      before do
        write_variant("old", capabilities: { "database" => { "version" => "17.2" } })
      end

      it { is_expected.to contain_exactly(end_with("version 17.2 is outside the contract's major 18")) }
    end

    context "with services and sections it cannot change" do
      let(:expected) do
        [
          "profiles/lean.yml: host is not a key of a profile",
          "profiles/lean.yml: services.docs is not a service of workspace.yml",
          "profiles/lean.yml: services.app may only be false, which turns the service off",
          "profiles/lean.yml: network.ingress is not a key of network",
          "profiles/lean.yml: policy.lifecycle must be one of ephemeral, persistent",
        ]
      end

      before do
        write_variant(
          "lean",
          services: { "docs" => false, "app" => true },
          network: { "ingress" => "nginx" },
          policy: { "lifecycle" => "forever" },
          host: {},
        )
      end

      it { is_expected.to eq(expected) }
    end

    context "with a file that is not a mapping" do
      before do
        write_variant_file("lean", "- cache\n")
      end

      it { is_expected.to eq(["profiles/lean.yml: must be a mapping"]) }
    end

    context "with a file that does not parse" do
      before do
        write_variant_file("lean", "capabilities: [")
      end

      it { is_expected.to contain_exactly(start_with("profiles/lean.yml: ")) }
    end

    context "when local.yml of an earlier release is the document" do
      before do
        File.write(File.join(pack_dir, "workspace.yml"), YAML.dump(workspace.except("capabilities")))
        File.write(File.join(pack_dir, "local.yml"), "kind: Configuration\n")
        write_variant("lean")
      end

      it { is_expected.to eq(["profiles/ #{described_class::NO_CONTRACT}"]) }
    end

    context "when the selected variant turns off what a service relies on" do
      let(:expected) do
        [
          "profiles/lean.yml: turns off capabilities.database, which app relies on (spec.database of its aethor.yml)",
          "profiles/lean.yml: turns off redis, which app requires (spec.requires of its aethor.yml)",
        ]
      end

      before do
        write_service_manifest("app", "requires" => %w[redis])
        write_variant("lean", capabilities: { "database" => false, "cache" => false })
        select_profile("lean")
      end

      it { is_expected.to eq(expected) }
    end

    context "when a variant nobody selected turns off what a service relies on" do
      before do
        write_service_manifest("app", {})
        write_variant("lean", capabilities: { "database" => false })
      end

      it { is_expected.to be_empty }
    end
  end

  describe ".reliance_errors" do
    subject(:errors) { described_class.reliance_errors(root, "lean") }

    before do
      write_pack
      write_variant("lean", **sections)
    end

    context "when the service has no database" do
      let(:sections) { { capabilities: { "database" => false } } }

      before do
        write_service_manifest("app", "database" => { "engine" => "none" })
      end

      it { is_expected.to be_empty }
    end

    context "when the variant also turns the service off" do
      let(:sections) { { capabilities: { "database" => false }, services: { "app" => false } } }

      before do
        write_service_manifest("app", {})
      end

      it { is_expected.to be_empty }
    end

    context "when the service has no aethor.yml" do
      let(:sections) { { capabilities: { "database" => false } } }

      it { is_expected.to be_empty }
    end

    context "when the variant turns off a facet the service requires" do
      let(:sections) { { capabilities: { "observability" => { "metrics" => false } } } }

      before do
        write_service_manifest("app", "requires" => %w[prometheus])
      end

      it { is_expected.to contain_exactly(include("turns off prometheus, which app requires")) }
    end
  end

  describe ".capability_errors" do
    context "with a change the contract accepts" do
      before do
        write_pack
      end

      it { expect(described_class.capability_errors(root, "cache" => false)).to be_empty }
    end

    context "with a version outside the contract's major" do
      before do
        write_pack
      end

      it "names it" do
        expect(described_class.capability_errors(root, "database" => { "version" => "17.2" }))
          .to eq(["capabilities.database.version 17.2 is outside the contract's major 18"])
      end
    end

    context "when local.yml of an earlier release is the document" do
      before do
        FileUtils.mkdir_p(pack_dir)
        File.write(File.join(pack_dir, "workspace.yml"), YAML.dump(workspace.except("capabilities")))
        File.write(File.join(pack_dir, "local.yml"), "kind: Configuration\n")
      end

      it { expect(described_class.capability_errors(root, {})).to eq([described_class::NO_CONTRACT]) }
    end
  end

  describe ".modules" do
    it "lists the modules, facets included" do
      expect(described_class.modules(capabilities)).to eq(%w[postgres redis prometheus])
    end
  end
end
