# frozen_string_literal: true

require "aethor/pipeline/pack/migration"

RSpec.describe Aethor::Pipeline::Pack::Migration, :without_host_file do
  subject(:plan) { described_class.plan(root) }

  include_context "with a seeded pack"

  let(:host_file) { Aethor::Config::HostFile.default }
  let(:workspace_path) { File.join(pack_dir, "workspace.yml") }

  before do
    make_bare_pack
  end

  describe ".plan" do
    it "takes the host's choices host.yml lacks" do
      expect(plan.host.keys).to eq(%w[runtime runtime_manager ingress dns tls])
    end

    it "takes the sections workspace.yml lacks" do
      expect(plan.workspace.keys).to eq(%w[network policy capabilities])
    end

    it "names the domain after the workspace" do
      expect(plan.workspace.dig("network", "domain")).to eq("sample.localhost")
    end

    it "notes the example's capabilities" do
      expect(plan.notes).to eq(["capabilities are the example's (database, gateway); keep what runs"])
    end

    it { is_expected.to be_needed }

    context "when host.yml already makes a choice" do
      before do
        host_file.write!("dns", "other")
      end

      it "leaves it" do
        expect(plan.host).not_to have_key("dns")
      end
    end

    context "with the local.yml of an earlier release" do
      before do
        make_legacy_pack
      end

      it "refuses it, naming the release that moves it" do
        expect { plan }
          .to raise_error(Aethor::Pipeline::Pack::ValidationError, /local\.yml is no longer read.*0\.10\.2/)
      end
    end
  end

  describe "Plan#apply!" do
    before do
      plan.apply!
    end

    it "writes the example's sections into workspace.yml" do
      expect(YAML.safe_load_file(workspace_path).keys).to include("network", "policy", "capabilities")
    end

    it "writes the host's choices into host.yml" do
      expect(host_file.read.keys).to include("runtime", "ingress", "dns", "tls")
    end

    it "leaves the pack nothing to migrate" do
      expect(described_class.plan(root)).not_to be_needed
    end
  end

  context "with a comment in workspace.yml" do
    before do
      File.write(workspace_path, "# The sample workspace.\n#{File.read(workspace_path)}")
      plan.apply!
    end

    it "keeps it" do
      expect(File.read(workspace_path)).to start_with("# The sample workspace.\n")
    end
  end
end
