# frozen_string_literal: true

require "fileutils"

# Community product boundary: one pack per ProductRoot, process-local active
# root selection, local-only seed, and neutral refusal of unsupported configurations.
#
# Cross-ProductRoot installation binding for durable roots is covered by
# spec/aethor/workspace/binding/installation_binding_spec.rb. Explicit ephemeral
# ProductRoots used here (allow_temp_root) do not claim or modify that
# persistent installation identity.
RSpec.describe Aethor::Pipeline::ProductRoot do
  let(:temp_roots) { CommunitySpecHelpers::TempRoots.new("aethor-community-boundary-") }
  let(:roots) { [] }

  def root
    roots.first
  end

  def secondary
    roots.last
  end

  def with_product_root(path, &block)
    described_class.with_explicit(path, &block)
  end

  def pack_paths
    Aethor::Pipeline::Pack::Paths
  end

  def pack_dir_path
    pack_paths.pack_dir(root)
  end

  def current_root
    described_class.current
  end

  def initialize_pack
    Aethor::Pipeline::Pack::Initializer.call(root)
  end

  def initialize_secondary_pack
    Aethor::Pipeline::Pack::Initializer.call(secondary)
  end

  def write_unsupported_configuration!(name: "review")
    directory = File.join(pack_dir_path, "other")
    FileUtils.mkdir_p(directory)
    File.write(File.join(directory, "#{name}.yml"), "kind: Other\n")
  end

  around do |example|
    temp_roots.call do |primary|
      temp_roots.call do |secondary|
        roots.push(primary, secondary)
        example.run
      end
    end
  end

  describe "local Community workspace seed" do
    let(:bundle) { Aethor::Pipeline::Pack::Loader.load(root) }
    let(:finding) { with_product_root(root) { Aethor::Pipeline::Doctor::Checks::UnsupportedConfigurations.call } }
    let!(:pack_dir) { initialize_pack }

    it "returns the pack directory" do
      expect(pack_dir).to eq(pack_paths.pack_dir(root))
    end

    it "writes the workspace file" do
      expect(File).to be_file(pack_paths.workspace_path(root))
    end

    it "takes the capabilities of the packaged example" do
      expect(Aethor::Pipeline::Pack::LocalSource.contract_workspace(root)).to include("capabilities")
    end

    it "writes the workspace file and the example's variants" do
      expect(Dir.children(pack_dir)).to contain_exactly("workspace.yml", "profiles")
    end

    it "names the workspace after its directory" do
      expect(bundle.workspace.metadata.name).to start_with("aethor-community-boundary-")
    end

    it "loads only the local configuration" do
      expect(bundle.configurations.keys).to eq(["local"])
    end

    it "reports no unsupported configurations" do
      expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
    end

    it "resolves the local configuration" do
      resolved = with_product_root(root) { Aethor::Pipeline::Pack::Resolver.resolve(root) }
      expect(resolved.configuration_name).to eq("local")
    end

    context "when initializing a second pack at the same ProductRoot without force" do
      it "refuses the second pack" do
        expect { initialize_pack }.to raise_error(Aethor::Pipeline::Pack::ValidationError, /pack already exists/)
      end
    end

    context "when the second pack was refused" do
      before do
        initialize_pack
      rescue Aethor::Pipeline::Pack::ValidationError
        nil
      end

      it "still has only the first pack's files" do
        expect(Dir.children(pack_dir)).to contain_exactly("workspace.yml", "profiles")
      end
    end
  end

  describe "process-local ProductRoot resolution" do
    let(:env_scope) { CommunitySpecHelpers::EnvScope.new }
    let(:selected) { with_product_root(secondary) { current_root } }

    before do
      initialize_pack
      initialize_secondary_pack
    end

    around do |example|
      env_scope.with({ "AETHOR_PRODUCT_ROOT" => root }, &example)
    end

    it "selects the explicit ProductRoot for the current process resolution" do
      expect(selected).to eq(File.expand_path(secondary))
    end

    it "does not select the environment ProductRoot while an explicit one is active" do
      expect(selected).not_to eq(File.expand_path(root))
    end

    it "restores the environment ProductRoot after the explicit block" do
      selected
      expect(current_root).to eq(File.expand_path(root))
    end
  end

  describe "explicit ephemeral ProductRoots" do
    before do
      initialize_pack
    end

    it "allows a second distinct ProductRoot without installation binding" do
      expect { initialize_secondary_pack }.not_to raise_error
    end

    context "when both roots are initialized" do
      before do
        initialize_secondary_pack
      end

      it "recognizes the first pack" do
        expect(described_class.pack?(root)).to be(true)
      end

      it "recognizes the second pack" do
        expect(described_class.pack?(secondary)).to be(true)
      end

      it "selects the first root when explicitly activated" do
        expect(with_product_root(root) { current_root }).to eq(File.expand_path(root))
      end

      it "selects the second root when explicitly activated" do
        expect(with_product_root(secondary) { current_root }).to eq(File.expand_path(secondary))
      end
    end
  end

  describe "unsupported configurations" do
    let(:finding) { with_product_root(root) { Aethor::Pipeline::Doctor::Checks::UnsupportedConfigurations.call } }
    let(:neutral_message) { "configuration review is not supported by this installation" }

    context "when an unsupported configuration is introduced" do
      before do
        initialize_pack
        write_unsupported_configuration!
      end

      it "refuses to resolve it" do
        expect { Aethor::Pipeline::Pack::Resolver.resolve(root, configuration: "review") }
          .to raise_error(Aethor::Pipeline::Pack::ValidationError, neutral_message)
      end

      it "still loads only the local configuration" do
        expect(Aethor::Pipeline::Pack::Loader.load(root).configurations.keys).to eq(["local"])
      end

      it "lists it as unsupported" do
        expect(Aethor::Pipeline::Pack::Loader.load(root).unsupported_configurations).to eq(["review"])
      end

      it "reports an error finding" do
        expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_ERROR)
      end

      it "reports the neutral message in the finding" do
        expect(finding.message).to eq(neutral_message)
      end

      it "refuses to build a target for it" do
        expect { Aethor::Pipeline::Reconcile::Engine.target(configuration: "review", instance: "one") }
          .to raise_error(Aethor::Pipeline::Reconcile::ValidationError, neutral_message)
      end
    end

    describe "CLI discovery and path resolution" do
      let(:names) { Aethor::Cli::CommandLoader.load.map(&:name) }

      it "discovers the local namespaces" do
        expect(names).to include("local", "workspace", "app")
      end

      it "refuses a namespace no directory provides" do
        expect { Aethor::Cli::CommandLoader.command_class_for_public_path("unknown_ns plan") }
          .to raise_error(ArgumentError, /not available in this installation/)
      end
    end
  end

  describe ".system_temp?" do
    let(:link) { File.join(Dir.tmpdir, "aethor-link-#{Process.pid}") }

    let(:durable) do
      File.join(REPO_ROOT, "tmp", "durable-root-#{Process.pid}").tap { |path| FileUtils.mkdir_p(path) }
    end

    after do
      FileUtils.rm_f(link)
      FileUtils.rm_rf(durable)
    end

    it "takes a directory under the system temp storage for temporary" do
      Dir.mktmpdir("aethor-temp-") { |path| expect(described_class.system_temp?(path)).to be(true) }
    end

    it "takes a link under the temp storage to a durable directory for durable" do
      File.symlink(durable, link)
      expect(described_class.system_temp?(link)).to be(false)
    end

    it "takes a path under the temp storage that does not exist yet for temporary" do
      expect(described_class.system_temp?(File.join(Dir.tmpdir, "aethor-missing-#{Process.pid}"))).to be(true)
    end
  end
end
