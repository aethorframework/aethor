# frozen_string_literal: true

require "aethor/pipeline/pack/migration"

RSpec.describe Aethor::Pipeline::Pack::Migration do
  subject(:plan) { described_class.plan(root) }

  include_context "with a seeded pack"

  let(:host_file) { Aethor::Config::HostFile.default }

  def render_compose
    Aethor::Pipeline::ProductRoot.allow_temp_root do
      Aethor::Pipeline::ProductRoot.with_explicit(root) do
        Aethor::Pipeline::Rendering::Engine.render_defaults(tls: :skip).content
      end
    end
  end

  before do
    make_legacy_pack
  end

  describe ".plan" do
    let(:choices) do
      {
        "runtime" => "docker",
        "runtime_manager" => "mise",
        "ingress" => { "adapter" => "traefik", "version" => "3.7" },
        "dns" => "docker",
        "tls" => "mkcert",
      }
    end

    it "takes the host's choices local.yml makes" do
      expect(plan.host).to eq(choices)
    end

    it "takes the sections workspace.yml lacks" do
      expect(plan.workspace.keys).to eq(%w[network policy capabilities])
    end

    it "gives the database its contract" do
      expect(plan.workspace.dig("capabilities", "database", "contract"))
        .to eq("engine" => "postgresql", "version" => "18")
    end

    it "makes the other profiles variants of the default" do
      expect(plan.profiles.dig("minimal", "capabilities"))
        .to eq("database" => { "resources" => false }, "cache" => false, "observability" => false)
    end

    it "is needed while local.yml is there" do
      expect(plan).to be_needed
    end

    context "when host.yml already makes a choice" do
      before do
        host_file.write!("dns", "other")
      end

      it "leaves it" do
        expect(plan.host).not_to have_key("dns")
      end
    end

    context "with services.skip and host.tools in local.yml" do
      before do
        local = File.join(pack_dir, "local.yml")
        document = YAML.safe_load_file(local).merge("services" => { "skip" => %w[app] })
        document["host"]["tools"] = { "all" => [{ "name" => "jq" }] }
        File.write(local, YAML.dump(document))
      end

      it "moves the skipped services to the machine's state" do
        expect(plan.skip).to eq(%w[app])
      end

      it "names the tools it no longer installs" do
        expect(plan.notes).to eq(["host.tools (jq) are no longer installed"])
      end
    end
  end

  describe "Plan#apply!" do
    let(:today) { render_compose }

    before do
      Aethor::Pipeline::Pack::ProfileSelection.write(root, "minimal")
    end

    it "renders the same Compose file afterwards" do
      expected = today
      plan.apply!
      expect(render_compose).to eq(expected)
    end

    it "keeps the comments of workspace.yml" do
      path = File.join(pack_dir, "workspace.yml")
      File.write(path, "# The sample workspace.\n#{File.read(path)}")
      plan.apply!
      expect(File.read(path)).to start_with("# The sample workspace.\n")
    end

    it "leaves the pack nothing to migrate" do
      plan.apply!
      expect(described_class.plan(root)).not_to be_needed
    end
  end

  describe "a workspace.yml that leaves its contract to aethor's defaults" do
    subject(:plan) { described_class.plan(root) }

    before do
      FileUtils.rm(File.join(pack_dir, "local.yml"))
      plan.apply!
    end

    it "writes the example's sections into workspace.yml" do
      expect(YAML.safe_load_file(File.join(pack_dir, "workspace.yml")).keys)
        .to include("network", "policy", "capabilities")
    end

    it "writes the host's defaults into host.yml" do
      expect(host_file.read.keys).to include("runtime", "ingress", "dns", "tls")
    end

    it "leaves nothing to aethor's defaults" do
      expect(described_class.plan(root)).not_to be_needed
    end
  end
end
