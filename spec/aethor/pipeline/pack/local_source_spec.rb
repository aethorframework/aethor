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

    context "without a local.yml in the pack" do
      before do
        write_pack
      end

      it "takes no profile of the packaged default" do
        expect(described_class.raw(root)[:profiles].keys).to eq(%i[default])
      end
    end

    context "with another profile still in local.yml" do
      before do
        write_pack(local: { "profiles" => { "minimal" => { "tls" => { "module" => "mkcert" } } } })
      end

      it "keeps it next to the default" do
        expect(described_class.raw(root)[:profiles].keys).to eq(%i[minimal default])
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

    context "with a variant and a local.yml profile of the same name" do
      before do
        write_pack(local: { "profiles" => { "minimal" => { "tls" => { "module" => "mkcert" } } } })
        write_variant("minimal", capabilities: { "cache" => false })
      end

      it "takes the variant" do
        expect(described_class.raw(root).dig(:profiles, :minimal).keys).to eq(%i[database observability ingress tls])
      end
    end

    context "with the variant this machine selected" do
      subject(:raw) { described_class.raw(root) }

      before do
        write_pack(local: { "services" => { "skip" => %w[docs] } })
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

      it "binds the packaged example's default profile" do
        expect(described_class.raw(root).dig(:profiles, :default)).to eq(example.dig(:profiles, :default))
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

    context "without the host's choices in its file" do
      let(:host) { {} }

      before do
        write_pack
      end

      it "takes the packaged defaults" do
        expect(described_class.raw(root).dig(:profiles, :default, :ingress)).to eq(module: "traefik", version: "3.7")
      end
    end

    context "with the local.yml of an earlier release and no capabilities in workspace.yml" do
      before do
        FileUtils.mkdir_p(pack_dir)
        File.write(File.join(pack_dir, "workspace.yml"), YAML.dump(workspace.except("capabilities")))
        File.write(File.join(pack_dir, "local.yml"), YAML.dump("kind" => "Configuration"))
      end

      it "reads local.yml as it is" do
        expect(described_class.raw(root)).to eq(kind: "Configuration")
      end

      it "is not from the contract" do
        expect(described_class.from_contract?(root)).to be(false)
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
