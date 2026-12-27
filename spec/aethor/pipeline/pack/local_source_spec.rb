# frozen_string_literal: true

require "aethor/pipeline/pack/local_source"

RSpec.describe Aethor::Pipeline::Pack::LocalSource do
  include TmpRoot

  include_context "with a contract pack"

  let(:example) do
    YAML.safe_load_file(File.join(REPO_ROOT, "spec", "fixtures", "legacy_pack", "local.yml"), symbolize_names: true)
  end

  describe ".raw" do
    context "with the example pack's local.yml moved to workspace.yml and the host's file" do
      subject(:raw) { described_class.raw(root) }

      before do
        write_pack
      end

      it "binds the example's default profile" do
        expect(raw.dig(:profiles, :default)).to eq(example.dig(:profiles, :default))
      end

      it "takes the example's network" do
        expect(raw[:network]).to eq(example[:network].compact)
      end

      it "takes the example's runtime, runtime manager and policy" do
        expect(raw.slice(:runtime, :host, :policy)).to eq(example.slice(:runtime, :host, :policy))
      end
    end

    context "without variants" do
      before do
        write_pack
      end

      it "has the default profile alone" do
        expect(described_class.raw(root)[:profiles].keys).to eq(%i[default])
      end
    end

    context "with the example's minimal profile as a variant" do
      before do
        write_pack
        write_variant(
          "minimal",
          capabilities: {
            "database" => { "resources" => false },
            "cache" => false, "observability" => false,
          },
        )
      end

      it "binds the example's minimal profile" do
        expect(described_class.raw(root).dig(:profiles, :minimal)).to eq(example.dig(:profiles, :minimal))
      end
    end

    context "with the variant this machine selected" do
      subject(:raw) { described_class.raw(root) }

      before do
        write_pack
        Aethor::Pipeline::Pack::MachineSkip.add(root, %w[docs])
        write_variant(
          "lean",
          services: { "app" => false },
          network: { "domain" => "lean.localhost" },
          policy: { "lifecycle" => "ephemeral" },
        )
        select_profile("lean")
      end

      it "takes its domain" do
        expect(raw.dig(:network, :domain)).to eq("lean.localhost")
      end

      it "resolves its policy over the workspace's" do
        expect(raw[:policy]).to eq(lifecycle: "ephemeral", destroy: "expected")
      end

      it "skips the services it turns off" do
        expect(raw.dig(:services, :skip)).to eq(%w[docs app])
      end
    end

    context "with a variant this machine did not select" do
      before do
        write_pack
        write_variant("lean", network: { "domain" => "lean.localhost" })
      end

      it "keeps the workspace's domain" do
        expect(described_class.raw(root).dig(:network, :domain)).to eq("sample.localhost")
      end
    end

    context "without capabilities in workspace.yml nor a local.yml" do
      before do
        FileUtils.mkdir_p(pack_dir)
        File.write(File.join(pack_dir, "workspace.yml"), YAML.dump(workspace.except("capabilities")))
      end

      it "refuses it, naming workspace.yml" do
        expect { described_class.raw(root) }
          .to raise_error(Aethor::Pipeline::Pack::ValidationError, /workspace\.yml says no capabilities/)
      end
    end

    context "with no capabilities in workspace.yml" do
      before do
        write_pack
        File.write(File.join(pack_dir, "workspace.yml"), YAML.dump(workspace.merge("capabilities" => {})))
      end

      it "runs only the host's ingress and TLS" do
        expect(described_class.raw(root).dig(:profiles, :default).keys).to eq(%i[ingress tls])
      end
    end

    context "with a host.yml that leaves choices out" do
      before do
        write_pack
        Aethor::Config::HostFile.default.delete!("dns")
        Aethor::Config::HostFile.default.delete!("tls")
      end

      it "refuses it, naming them" do
        expect { described_class.raw(root) }
          .to raise_error(Aethor::Pipeline::Pack::ValidationError, /host\.yml does not choose dns, tls/)
      end
    end

    context "with the services this machine leaves out" do
      before do
        write_pack
        Aethor::Pipeline::Pack::MachineSkip.add(root, %w[app])
      end

      it "skips them" do
        expect(described_class.raw(root).dig(:services, :skip)).to eq(%w[app])
      end
    end
  end

  describe ".binding" do
    it "folds the resources into the binding and drops the contract" do
      expect(described_class.binding(capabilities["database"]))
        .to eq("module" => "postgres", "version" => "18.6", "memory" => "512Mi")
    end
  end
end
