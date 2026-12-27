# frozen_string_literal: true

require "aethor/pipeline/pack/migration/defaults"

RSpec.describe Aethor::Pipeline::Pack::Migration::Defaults do
  subject(:defaults) { described_class.new(product_root: root) }

  include_context "with a seeded pack"

  let(:workspace_path) { File.join(pack_dir, "workspace.yml") }

  before do
    make_bare_pack
  end

  describe "#workspace_sections" do
    it "takes the example's sections" do
      expect(defaults.workspace_sections.keys).to eq(%w[network policy capabilities])
    end

    it "names the domain after the workspace" do
      expect(defaults.workspace_sections["network"]).to eq("domain" => "sample.localhost")
    end

    context "when workspace.yml already has its network" do
      before do
        own = YAML.safe_load_file(workspace_path).merge("network" => { "domain" => "acme.localhost" })
        File.write(workspace_path, YAML.dump(own))
      end

      it "leaves it" do
        expect(defaults.workspace_sections).not_to have_key("network")
      end
    end
  end

  describe "#notes" do
    it "names the example's capabilities" do
      expect(defaults.notes).to eq(["capabilities are the example's (database, gateway); keep what runs"])
    end

    context "when workspace.yml has its capabilities" do
      before do
        File.write(workspace_path, YAML.dump(YAML.safe_load_file(workspace_path).merge("capabilities" => {})))
      end

      it { expect(defaults.notes).to be_empty }
    end
  end

  describe ".host", :without_host_file do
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
  end

  describe ".example" do
    it "reads the example pack's workspace.yml" do
      expect(described_class.example).to include("capabilities")
    end
  end
end
