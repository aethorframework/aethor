# frozen_string_literal: true

require "fileutils"
require "time"
require "tmpdir"
require "yaml"

# Community installation identity: one durable ProductRoot binding per OS user.
RSpec.describe Aethor::Workspace::Binding::InstallationBinding do
  let(:primary) { durable_root("primary") }
  let(:secondary) { durable_root("secondary") }
  let(:kit) { CommunitySpecHelpers::Kit.new }

  def sandbox
    kit.sandbox
  end

  def copy_pack(source, destination)
    kit.pack_copier.call(source, destination)
  end

  def installation_state
    Aethor::Workspace::Binding::InstallationState
  end

  def installation_error
    Aethor::Workspace::Binding::InstallationError
  end

  def validation_error
    Aethor::Pipeline::Pack::ValidationError
  end

  def initializer
    Aethor::Pipeline::Pack::Initializer
  end

  def product_root
    Aethor::Pipeline::ProductRoot
  end

  def with_env(overrides, &block)
    kit.env_scope.with(overrides, &block)
  end

  def durable_root(name)
    kit.durable_roots.create(sandbox, name)
  end

  def with_product_root(root, &block)
    kit.product_root.with_explicit(root, &block)
  end

  def with_temp_root(&block)
    kit.temp_roots.call(&block)
  end

  def state_path
    installation_state.state_path
  end

  def read_bound_root
    installation_state.read&.product_root
  end

  def ignoring(error_class)
    yield
  rescue error_class
    nil
  end

  def require_pack_in(root)
    with_product_root(root) { product_root.require_pack! }
  end

  def race
    CommunitySpecHelpers::ForkedRace.new(installation_error) { |root| initializer.call(root) }
  end

  def seed_and_copy(source, destination)
    initializer.call(source)
    copy_pack(source, destination)
  end

  around do |example|
    kit.isolated_state.call { example.run }
  end

  describe "fresh durable seed" do
    subject(:binding_state) { installation_state.read }

    before do
      initializer.call(primary)
    end

    it { expect(binding_state.schema_version).to eq(1) }
    it { expect(binding_state.product_root).to eq(File.realpath(primary)) }
    it { expect(binding_state.bound_at).not_to be_empty }
    it { expect(File).to be_file(state_path) }
  end

  describe "existing unbound workspace" do
    before do
      initializer.call(primary)
      FileUtils.rm_f(state_path)
    end

    it "has no binding before the first workspace operation" do
      expect(read_bound_root).to be_nil
    end

    it "serves the first genuine workspace operation" do
      expect(require_pack_in(primary)).to eq(primary)
    end

    context "when the first genuine workspace operation ran" do
      before do
        require_pack_in(primary)
      end

      it "claim-binds the workspace" do
        expect(read_bound_root).to eq(File.realpath(primary))
      end
    end
  end

  describe "second distinct ProductRoot" do
    before do
      initializer.call(primary)
    end

    it "refuses seed of a different durable root" do
      expect { initializer.call(secondary) }
        .to raise_error(installation_error, CommunitySpecHelpers::BoundPattern.new(primary).to_regexp)
    end

    it "refuses selection of a different durable root" do
      copy_pack(primary, secondary)
      expect { require_pack_in(secondary) }
        .to raise_error(installation_error, CommunitySpecHelpers::BoundPattern.new(primary).to_regexp)
    end

    context "when the seed was refused" do
      before do
        ignoring(installation_error) { initializer.call(secondary) }
      end

      it "does not initialize the secondary root" do
        expect(product_root.pack?(secondary)).to be(false)
      end

      it "keeps the original binding" do
        expect(read_bound_root).to eq(File.realpath(primary))
      end
    end

    context "when the selection was refused" do
      before do
        copy_pack(primary, secondary)
        ignoring(installation_error) { require_pack_in(secondary) }
      end

      it "keeps the original binding" do
        expect(read_bound_root).to eq(File.realpath(primary))
      end
    end
  end

  describe "canonical path equivalence" do
    let(:relative) { File.join(sandbox, "workspaces", "..", "workspaces", "primary") }

    before do
      initializer.call(primary)
    end

    it "treats equivalent canonical paths as the same binding" do
      expect(require_pack_in(relative)).to eq(File.expand_path(relative))
    end

    it "keeps the original binding" do
      require_pack_in(relative)
      expect(read_bound_root).to eq(File.realpath(primary))
    end
  end

  describe "symlink targets" do
    context "when the symlink resolves to a different ProductRoot" do
      let(:link) { File.join(sandbox, "link-other") }

      before do
        seed_and_copy(primary, secondary)
        File.symlink(secondary, link)
      end

      it "refuses the symlink" do
        expect { require_pack_in(link) }.to raise_error(installation_error, /bound to ProductRoot/)
      end

      it "keeps the original binding" do
        ignoring(installation_error) { require_pack_in(link) }
        expect(read_bound_root).to eq(File.realpath(primary))
      end
    end

    context "when the symlink resolves to the bound ProductRoot" do
      let(:link) { File.join(sandbox, "link-primary") }

      before do
        initializer.call(primary)
        File.symlink(primary, link)
      end

      it "accepts the symlink" do
        expect(require_pack_in(link)).to eq(File.expand_path(link))
      end

      it "keeps the original binding" do
        require_pack_in(link)
        expect(read_bound_root).to eq(File.realpath(primary))
      end
    end
  end

  describe "malformed and inaccessible state" do
    def unsupported_state
      {
        "schema_version" => 99,
        "product_root" => File.realpath(primary),
        "bound_at" => Time.now.utc.iso8601,
      }
    end

    before do
      initializer.call(primary)
    end

    it "fails closed for malformed installation state" do
      File.write(state_path, "not: valid: yaml: [")
      expect { require_pack_in(primary) }.to raise_error(installation_error, /malformed/)
    end

    it "fails closed for unsupported schema versions" do
      File.write(state_path, YAML.dump(unsupported_state))
      expect { require_pack_in(primary) }.to raise_error(installation_error, /unsupported/)
    end

    it "fails closed when installation state is inaccessible" do
      FileUtils.rm_f(state_path)
      FileUtils.mkdir_p(state_path)
      expect { require_pack_in(primary) }.to raise_error(installation_error, /inaccessible/)
    end
  end

  describe "stale bound workspace" do
    let(:bound) { File.realpath(primary) }

    before do
      seed_and_copy(primary, secondary)
      bound
      FileUtils.rm_rf(primary)
    end

    it "does not automatically rebind to another workspace" do
      expect { require_pack_in(secondary) }
        .to raise_error(installation_error, /bound to ProductRoot #{Regexp.escape(bound)}/)
    end

    it "keeps the original binding" do
      ignoring(installation_error) { require_pack_in(secondary) }
      expect(read_bound_root).to eq(bound)
    end

    it "says the bound root no longer holds a workspace pack" do
      expect { require_pack_in(secondary) }.to raise_error(installation_error, /no longer holds a workspace pack/)
    end

    it "suggests rebinding to the requested root" do
      expect { require_pack_in(secondary) }
        .to raise_error(installation_error, /aethor init --rebind -w #{Regexp.escape(File.realpath(secondary))}/)
    end
  end

  describe "seed with a stale binding" do
    before do
      initializer.call(primary)
      FileUtils.rm_rf(File.join(primary, ".aethor"))
    end

    it "seeds the new root" do
      initializer.call(secondary)
      expect(product_root.pack?(secondary)).to be(true)
    end

    it "moves the binding to the new root" do
      initializer.call(secondary)
      expect(read_bound_root).to eq(File.realpath(secondary))
    end
  end

  describe "seed with an explicit rebind" do
    before do
      initializer.call(primary)
    end

    it "moves a live binding to the new root" do
      initializer.call(secondary, binding: :move)
      expect(read_bound_root).to eq(File.realpath(secondary))
    end

    it "keeps the previous workspace pack" do
      initializer.call(secondary, binding: :move)
      expect(product_root.pack?(primary)).to be(true)
    end

    it "refuses the same seed without rebind and suggests it" do
      expect { initializer.call(secondary) }.to raise_error(installation_error, /init --rebind/)
    end
  end

  describe "concurrent first binds" do
    let!(:outcomes) { race.run([primary, secondary]) }

    it "produces exactly one winner" do
      expect(outcomes.count { |status, _| status == :ok }).to eq(1)
    end

    it "produces exactly one loser" do
      expect(outcomes.count { |status, _| status == :error }).to eq(1)
    end

    it "binds one of the contenders" do
      expect([File.realpath(primary), File.realpath(secondary)]).to include(read_bound_root)
    end

    it "initializes exactly one of the contenders" do
      expect(product_root.pack?(primary) ^ product_root.pack?(secondary)).to be(true)
    end
  end

  describe "explicit rebind" do
    context "with a valid initialized durable target" do
      let!(:result) do
        seed_and_copy(primary, secondary)
        described_class.rebind!(secondary)
      end

      it { expect(result[:previous]).to eq(File.realpath(primary)) }
      it { expect(result[:current]).to eq(File.realpath(secondary)) }
      it { expect(read_bound_root).to eq(File.realpath(secondary)) }
    end

    context "with a missing target" do
      before do
        initializer.call(primary)
      end

      it "refuses the rebind" do
        expect { described_class.rebind!(File.join(sandbox, "missing")) }
          .to raise_error(installation_error, /not an initialized workspace/)
      end
    end

    context "when rebind validation fails" do
      before do
        initializer.call(primary)
      end

      it "refuses a blank target" do
        expect { described_class.rebind!("") }.to raise_error(installation_error, /explicit ProductRoot/)
      end

      it "preserves the previous binding after a blank target" do
        ignoring(installation_error) { described_class.rebind!("") }
        expect(read_bound_root).to eq(File.realpath(primary))
      end

      it "refuses a temporary target" do
        with_temp_root do |temp|
          initializer.call(temp)
          expect { described_class.rebind!(temp) }.to raise_error(installation_error, /temporary ProductRoot/)
        end
      end

      it "preserves the previous binding after a temporary target" do
        with_temp_root do |temp|
          initializer.call(temp)
          ignoring(installation_error) { described_class.rebind!(temp) }
        end
        expect(read_bound_root).to eq(File.realpath(primary))
      end
    end
  end

  describe "force seed" do
    let(:replace_mode) { initializer::MODE_REPLACE }

    before do
      initializer.call(primary)
    end

    it "cannot retarget the installation binding" do
      expect { initializer.call(secondary, mode: replace_mode) }
        .to raise_error(installation_error, /bound to ProductRoot/)
    end

    context "when the forced seed was refused" do
      before do
        ignoring(installation_error) { initializer.call(secondary, mode: replace_mode) }
      end

      it "keeps the original binding" do
        expect(read_bound_root).to eq(File.realpath(primary))
      end

      it "does not initialize the secondary root" do
        expect(product_root.pack?(secondary)).to be(false)
      end
    end
  end

  describe "temporary roots with an explicit ephemeral override" do
    let!(:selection) do
      with_temp_root do |root|
        initializer.call(root)
        [root, require_pack_in(root)]
      end
    end

    it "serves the temporary root" do
      expect(selection.last).to eq(selection.first)
    end

    it "does not claim the installation binding" do
      expect(read_bound_root).to be_nil
    end

    it "writes no installation state" do
      expect(File).not_to exist(state_path)
    end
  end

  describe "temporary roots when AETHOR_ALLOW_TEMP_PRODUCT_ROOT=1" do
    let!(:selection) do
      with_env("AETHOR_ALLOW_TEMP_PRODUCT_ROOT" => "1") do
        Dir.mktmpdir("aethor-community-env-temp-") do |root|
          initializer.call(root)
          [root, require_pack_in(root)]
        end
      end
    end

    it "serves the temporary root" do
      expect(selection.last).to eq(selection.first)
    end

    it "does not claim the installation binding" do
      expect(read_bound_root).to be_nil
    end

    it "writes no installation state" do
      expect(File).not_to exist(state_path)
    end
  end

  describe "temporary roots with an ordinary OS-temp seed and a durable binding" do
    let(:temp) { Dir.mktmpdir("aethor-community-user-temp-") }

    before do
      initializer.call(primary)
    end

    after do
      FileUtils.remove_entry(temp)
    end

    it "refuses the seed" do
      expect { initializer.call(temp) }.to raise_error(validation_error, /refuses OS temporary storage/)
    end

    it "cannot bypass the durable binding through selection" do
      expect { require_pack_in(temp) }
        .to raise_error(validation_error, /refuses OS temporary storage|product pack missing/)
    end

    context "when the seed was refused" do
      before do
        ignoring(validation_error) { initializer.call(temp) }
      end

      it "does not initialize the temporary root" do
        expect(product_root.pack?(temp)).to be(false)
      end

      it "keeps the durable binding" do
        expect(read_bound_root).to eq(File.realpath(primary))
      end
    end
  end

  describe "temporary roots with multiple ordinary OS-temp ProductRoots and no durable binding" do
    let(:temps) { [Dir.mktmpdir("aethor-community-user-temp-a-"), Dir.mktmpdir("aethor-community-user-temp-b-")] }

    after do
      FileUtils.rm_rf(temps)
    end

    it "refuses the first seed" do
      expect { initializer.call(temps.first) }.to raise_error(validation_error, /refuses OS temporary storage/)
    end

    it "refuses the second seed" do
      expect { initializer.call(temps.last) }
        .to raise_error(validation_error, /refuses OS temporary storage/)
    end

    context "when both seeds were refused" do
      before do
        temps.each { |root| ignoring(validation_error) { initializer.call(root) } }
      end

      it { expect(product_root.pack?(temps.first)).to be(false) }
      it { expect(product_root.pack?(temps.last)).to be(false) }
      it { expect(read_bound_root).to be_nil }
      it { expect(File).not_to exist(state_path) }
    end
  end

  describe "informational commands" do
    before do
      initializer.call(primary)
      FileUtils.rm_f(state_path)
    end

    it "load the command catalog" do
      expect(Aethor::Cli::CommandLoader.load.map(&:name)).to include("help", "workspace")
    end

    it "report the current ProductRoot" do
      expect(with_product_root(primary) { product_root.current }).to eq(File.expand_path(primary))
    end

    it "report the pack as present" do
      expect(with_product_root(primary) { product_root.pack? }).to be(true)
    end

    it "do not claim the installation binding" do
      Aethor::Cli::CommandLoader.load
      with_product_root(primary) { [product_root.current, product_root.pack?] }
      expect(read_bound_root).to be_nil
    end
  end

  describe "with the installation binding policy off" do
    before do
      Aethor::Extensions.register("policy-off") { |extension| extension.policy(:installation_binding, false) }
    end

    around do |example|
      kit.extensions_reset.call { example.run }
    end

    it "seeds the first distinct ProductRoot" do
      expect { initializer.call(primary) }.not_to raise_error
    end

    it "seeds the second distinct ProductRoot" do
      expect { initializer.call(secondary) }.not_to raise_error
    end

    context "when both roots are seeded" do
      before do
        initializer.call(primary)
        initializer.call(secondary)
      end

      it "writes no installation state" do
        expect(File).not_to exist(state_path)
      end

      it "selects the first root" do
        expect(require_pack_in(primary)).to eq(primary)
      end

      it "selects the second root" do
        expect(require_pack_in(secondary)).to eq(secondary)
      end

      it "refuses an explicit rebind" do
        expect { described_class.rebind!(secondary) }
          .to raise_error(installation_error, /not available in this installation/)
      end
    end
  end

  describe "local-only seed retention" do
    let(:pack_dir) { Aethor::Pipeline::Pack::Paths.pack_dir(primary) }

    before do
      initializer.call(primary)
    end

    it "seeds no configuration file" do
      expect(File).not_to exist(File.join(pack_dir, "local.yml"))
    end

    it "refuses to resolve an unsupported configuration" do
      FileUtils.mkdir_p(File.join(pack_dir, "other"))
      File.write(File.join(pack_dir, "other", "review.yml"), "kind: Other\n")
      expect { Aethor::Pipeline::Pack::Resolver.resolve(primary, configuration: "review") }
        .to raise_error(validation_error, /configuration review is not supported by this installation/)
    end
  end
end
