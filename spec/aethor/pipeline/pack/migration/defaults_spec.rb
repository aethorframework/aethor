# frozen_string_literal: true

require "aethor/pipeline/pack/migration/defaults"

RSpec.describe Aethor::Pipeline::Pack::Migration::Defaults do
  subject(:defaults) { described_class.new(product_root: root) }

  include_context "with a seeded pack"

  let(:workspace_path) { File.join(pack_dir, "workspace.yml") }

  before do
    make_legacy_pack
  end

  describe "#workspace_sections" do
    context "with a pack that still has local.yml" do
      it { expect(defaults.workspace_sections).to eq({}) }
    end

    context "without local.yml" do
      before do
        FileUtils.rm(File.join(pack_dir, "local.yml"))
      end

      it "takes the example's sections" do
        expect(defaults.workspace_sections.keys).to eq(%w[network policy capabilities])
      end
    end

    context "when workspace.yml already has its network" do
      before do
        FileUtils.rm(File.join(pack_dir, "local.yml"))
        own = YAML.safe_load_file(workspace_path).merge("network" => { "domain" => "acme.localhost" })
        File.write(workspace_path, YAML.dump(own))
      end

      it "leaves it" do
        expect(defaults.workspace_sections).not_to have_key("network")
      end
    end
  end

  describe "#notes" do
    context "without local.yml" do
      before do
        FileUtils.rm(File.join(pack_dir, "local.yml"))
      end

      it "names the default domain" do
        expect(defaults.notes).to eq(["network.domain is sample.localhost, aethor's default; set the workspace's own"])
      end
    end

    context "with a pack that still has local.yml" do
      it { expect(defaults.notes).to be_empty }
    end
  end

  describe ".host" do
    it "takes the packaged host choices" do
      expect(described_class.host.keys).to include("runtime", "ingress", "tls")
    end

    context "when host.yml already makes a choice" do
      before do
        Aethor::Config::HostFile.default.write!("dns", "other")
      end

      it "leaves it" do
        expect(described_class.host).not_to have_key("dns")
      end
    end

    context "with choices about to be written" do
      it "leaves them" do
        expect(described_class.host("tls" => "none")).not_to have_key("tls")
      end
    end
  end

  describe ".example" do
    it "reads the example pack's workspace.yml" do
      expect(described_class.example).to include("capabilities")
    end
  end
end
