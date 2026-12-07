# frozen_string_literal: true

require "digest"
require "fileutils"
require "open3"
require "rubygems/package"
require "tmpdir"

load File.expand_path("../../script/installed_gem_acceptance", __dir__)

# Content digest of the files on disk that git tracks or would track (not ignored).
#
# Unlike `git status`, it does not change when something only stages files (including a
# deletion), commits or moves HEAD (an IDE, a commit) while the acceptance run is in progress:
# only paths that exist on disk count, with their content.
class WorkTree
  def initialize(root)
    @root = root
  end

  # @return [String]
  def digest
    listing, = Open3.capture2("git", "ls-files", "-z", "--cached", "--others", "--exclude-standard", chdir: @root)
    lines = listing.split("\0").uniq.sort.filter_map { |path| line_for(path) }
    Digest::SHA256.hexdigest(lines.join("\n"))
  end

  private

  # @return [String, nil] +nil+ when the path is not a file on disk
  def line_for(path)
    full = File.join(@root, path)
    "#{path}:#{Digest::SHA256.file(full).hexdigest}" if File.file?(full)
  end
end

# Builds a minimal, file-less .gem so dependency resolution can read its spec.
class FixtureGem
  ATTRIBUTES = {
    summary: "acceptance fixture",
    authors: ["fixture"],
    email: "fixture@example.com",
    files: [],
  }.freeze

  def initialize(name, version)
    @name = name
    @version = version
  end

  def build_into(cache_dir)
    path = File.join(cache_dir, "#{@name}-#{@version}.gem")
    Gem::Package.build(specification, true, false, path)
    path
  end

  private

  def specification
    Gem::Specification.new(@name, @version).tap do |spec|
      ATTRIBUTES.each { |attribute, value| spec.public_send(:"#{attribute}=", value) }
    end
  end
end

# Runs the end-to-end acceptance script once per environment and records
# repository and global-config state before and after, so examples can share it.
module AcceptanceRun
  SCRIPT = File.join(InstalledGemAcceptance::COMMUNITY_ROOT, "script/installed_gem_acceptance")
  # Captured script output, exit status and repository state around the run.
  Outcome = Struct.new(:output, :status, :before, :after)
  RUNS = Hash.new { |runs, env| runs[env] = execute(env) }

  class << self
    def for(env)
      RUNS[env]
    end

    private

    def execute(env)
      before = snapshot
      output, status = Bundler.with_unbundled_env { Open3.capture2e(env, SCRIPT) }
      Outcome.new(output, status, before, snapshot)
    end

    def snapshot
      {
        community: WorkTree.new(InstalledGemAcceptance::COMMUNITY_ROOT).digest,
        fingerprint: InstalledGemAcceptance.global_config_fingerprint,
      }
    end
  end
end

RSpec.describe InstalledGemAcceptance do
  def community_root
    described_class::COMMUNITY_ROOT
  end

  def digest_tree(paths)
    paths.map do |path|
      full = File.join(community_root, path)
      next "#{path}:absent" unless File.exist?(full)

      "#{path}:#{Digest::SHA256.file(full).hexdigest}"
    end
  end

  describe "script/generate_manifest --check" do
    let(:manifest) { File.join(community_root, "MANIFEST") }
    let!(:digest_before) { Digest::SHA256.file(manifest).hexdigest }
    let(:result) { Open3.capture2e(File.join(community_root, "script/generate_manifest"), "--check") }

    it "succeeds when MANIFEST is already correct" do
      expect(result.last).to be_success
    end

    it "reports MANIFEST OK" do
      expect(result.first).to include("MANIFEST OK")
    end

    it "is read-only" do
      result
      expect(Digest::SHA256.file(manifest).hexdigest).to eq(digest_before)
    end
  end

  describe ".validate_manifest!" do
    let(:tracked) { %w[MANIFEST aethor.gemspec] }
    let!(:digests_before) { digest_tree(tracked) }

    it "accepts the checked-in MANIFEST" do
      expect { described_class.validate_manifest! }.not_to raise_error
    end

    it "does not rewrite MANIFEST or the gemspec" do
      described_class.validate_manifest!
      expect(digest_tree(tracked)).to eq(digests_before)
    end
  end

  describe ".build_gem!" do
    let(:tmp) { Dir.mktmpdir("aethor-b41-build-spec-") }
    let(:stage) { File.join(tmp, "stage") }
    let(:build) { File.join(tmp, "build") }
    let(:gem_path) { described_class.build_gem!(stage, build) }
    let!(:checkout_before) { checkout_state }

    def checkout_state
      digest_tree(%w[MANIFEST]) + Dir.glob(File.join(community_root, "*.gem"))
    end

    before do
      FileUtils.mkdir_p([stage, build])
    end

    after do
      FileUtils.remove_entry(tmp) if File.directory?(tmp)
    end

    it "builds a gem file" do
      expect(File).to be_file(gem_path)
    end

    it "builds outside the Community checkout" do
      expect(gem_path).to start_with(build)
    end

    it "leaves the Community checkout untouched" do
      gem_path
      expect(checkout_state).to eq(checkout_before)
    end

    it "produces a package matching the MANIFEST" do
      expect { described_class.assert_manifest_matches_package!(gem_path) }.not_to raise_error
    end
  end

  describe ".resolve_offline_dependency!" do
    let(:dependency) { Gem::Dependency.new("fixture-dep", "~> 1.0") }
    let(:cache_dir) { Dir.mktmpdir("aethor-resolve-spec-") }
    let(:local_spec) { nil }
    let(:resolved) { described_class.resolve_offline_dependency!(dependency) }

    def write_fixture_gem(name:, version:)
      FixtureGem.new(name, version).build_into(cache_dir)
    end

    before do
      ENV["AETHOR_ACCEPTANCE_GEM_CACHE"] = cache_dir
      allow(described_class).to receive(:acceptance_gem_cache_dirs).and_return([cache_dir])
      allow(described_class).to receive(:find_local_spec).with(dependency).and_return(local_spec)
    end

    around do |example|
      previous_cache = ENV.fetch("AETHOR_ACCEPTANCE_GEM_CACHE", nil)
      example.run
    ensure
      ENV["AETHOR_ACCEPTANCE_GEM_CACHE"] = previous_cache
      FileUtils.remove_entry(cache_dir) if File.directory?(cache_dir)
    end

    context "when only a cached .gem exists" do
      let!(:gem_path) { write_fixture_gem(name: "fixture-dep", version: "1.2.3") }

      it "resolves the cached version" do
        expect(resolved.first.version.to_s).to eq("1.2.3")
      end

      it "returns the cached gem path" do
        expect(resolved.last).to eq(gem_path)
      end
    end

    context "when a compatible installed spec exists" do
      let!(:installed_gem) { write_fixture_gem(name: "fixture-dep", version: "1.4.0") }

      let(:local_spec) do
        Gem::Specification.new do |s|
          s.name = "fixture-dep"
          s.version = "1.4.0"
          s.summary = "installed"
          s.authors = ["fixture"]
          s.files = []
        end
      end

      before do
        write_fixture_gem(name: "fixture-dep", version: "1.0.0")
      end

      it "prefers the installed spec over the cache" do
        expect(resolved.first).to equal(local_spec)
      end

      it "returns the installed gem path" do
        expect(resolved.last).to eq(installed_gem)
      end
    end

    context "when the cached version is outside the declared requirement" do
      before do
        write_fixture_gem(name: "fixture-dep", version: "2.0.0")
      end

      it "rejects it" do
        expect { resolved }
          .to output(/missing offline dependency: fixture-dep /).to_stderr
          .and raise_error(SystemExit)
      end
    end

    context "when neither installed nor cached gems satisfy" do
      it "aborts clearly" do
        expect { resolved }
          .to output(/missing offline dependency: fixture-dep \(~> 1\.0\)/).to_stderr
          .and raise_error(SystemExit)
      end
    end

    context "when multiple compatible cached versions exist" do
      before do
        write_fixture_gem(name: "fixture-dep", version: "1.0.0")
        write_fixture_gem(name: "fixture-dep", version: "1.1.0")
      end

      it "reports ambiguity" do
        expect { resolved }
          .to output(/ambiguous offline dependency: fixture-dep .* matches 1\.0\.0, 1\.1\.0/).to_stderr
          .and raise_error(SystemExit)
      end
    end

    context "when a cached gem is invalid next to a valid candidate" do
      let!(:valid) do
        File.write(File.join(cache_dir, "fixture-dep-1.0.0.gem"), "not-a-gem")
        write_fixture_gem(name: "fixture-dep", version: "1.2.0")
      end

      it "skips the invalid gem and resolves the valid version" do
        expect(resolved.first.version.to_s).to eq("1.2.0")
      end

      it "returns the valid gem path" do
        expect(resolved.last).to eq(valid)
      end
    end
  end

  describe ".resolve_local_dependency_gems!" do
    context "when no spec or cached gem exists" do
      let(:tmp) { Dir.mktmpdir("aethor-resolve-missing-") }

      before do
        allow(described_class).to receive_messages(find_local_spec: nil, acceptance_gem_cache_dirs: [tmp])
      end

      after do
        FileUtils.remove_entry(tmp) if File.directory?(tmp)
      end

      it "aborts with the exact missing dependency name" do
        expect { described_class.resolve_local_dependency_gems! }
          .to output(/missing offline dependency: /).to_stderr
          .and raise_error(SystemExit)
      end
    end

    context "when an installed dependency .gem file is absent locally" do
      before do
        allow(described_class).to receive(:find_cached_gem_file).and_return(nil)
      end

      it "aborts" do
        expect { described_class.resolve_local_dependency_gems! }
          .to output(/missing offline dependency gem file: /).to_stderr
          .and raise_error(SystemExit)
      end
    end
  end

  describe ".install_gem_offline!" do
    let(:tmp) { Dir.mktmpdir("aethor-b41-install-spec-") }
    let(:home_gemrc) { File.join(Dir.home, ".gemrc") }
    let(:commands) { [] }
    let(:install_args) { commands.find { |args| args.flatten.include?("install") }.flatten }
    let!(:gemrc_before) { gemrc_digest }

    def gemrc_digest
      File.exist?(home_gemrc) ? Digest::SHA256.file(home_gemrc).hexdigest : :absent
    end

    before do
      fake_gem = File.join(tmp, "aethor-0.0.0.gem")
      File.write(fake_gem, "not-a-real-gem")
      allow(described_class).to receive(:resolve_local_dependency_gems!).and_return([])
      allow(Open3).to receive(:capture2e) do |*args|
        commands << args
        ["ok", instance_double(Process::Status, success?: true)]
      end
      described_class.install_gem_offline!(fake_gem, File.join(tmp, "gem_home"))
    end

    after do
      FileUtils.remove_entry(tmp) if File.directory?(tmp)
    end

    it "installs with --local and --ignore-dependencies" do
      expect(install_args).to include("--local", "--ignore-dependencies")
    end

    it "does not clear gem sources" do
      expect(install_args).not_to include("--clear-sources")
    end

    it "leaves ~/.gemrc untouched" do
      expect(gemrc_digest).to eq(gemrc_before)
    end
  end

  describe ".forbidden_checkout_roots" do
    it "forbids only the checkout itself" do
      expect(described_class.forbidden_checkout_roots).to eq([File.realpath(community_root)])
    end
  end

  describe ".assert_no_extension_gems!" do
    let(:gem_home) { Dir.mktmpdir("aethor-extension-check-") }
    let(:specifications) { File.join(gem_home, "specifications") }

    def write_spec(name, metadata = {})
      spec = Gem::Specification.new(name, "1.0.0") { |gem_spec| gem_spec.metadata = metadata }
      File.write(File.join(specifications, "#{name}-1.0.0.gemspec"), spec.to_ruby)
    end

    before do
      FileUtils.mkdir_p(specifications)
      write_spec("plain")
    end

    after do
      FileUtils.remove_entry(gem_home)
    end

    it "accepts a gem home without extension gems" do
      expect { described_class.assert_no_extension_gems!(gem_home) }.to output(/NO_EXTENSION_GEMS_OK/).to_stdout
    end

    it "refuses a gem home holding an extension gem" do
      write_spec("sample-extension", "aethor_extension" => "sample/boot")
      expect { described_class.assert_no_extension_gems!(gem_home) }.to raise_error(SystemExit)
    end
  end

  describe "end-to-end offline acceptance", :acceptance, :slow do
    pass_markers = [
      "package_version=",
      "package_sha256=",
      "installed_gem_root=",
      "PACKAGE_CONTENTS_OK",
      "BOOT_OK",
      "ASSETS_OK",
      "PACKAGE_MANAGERS_OK",
      "CLI_OK",
      "PRODUCT_WORKFLOWS_OK",
      "WORKFLOW_SECOND_ROOT_REFUSED_OK",
      "WORKFLOW_UNKNOWN_NAMESPACE_REFUSED_OK",
      "NO_EXTENSION_GEMS_OK",
      "GEM_ROOT_UNWRITTEN_OK",
      "META_OK",
      "offline_deps=",
      "ACCEPTANCE PASS",
    ]

    context "with an isolated gem home" do
      subject(:run) { AcceptanceRun.for({}) }

      it "succeeds" do
        expect(run.status).to be_success
      end

      pass_markers.each do |marker|
        it "reports #{marker}" do
          expect(run.output).to include(marker)
        end
      end

      it "does not write the Community checkout" do
        expect(run.after[:community]).to eq(run.before[:community])
      end

      it "does not change the global config" do
        expect(run.after[:fingerprint]).to eq(run.before[:fingerprint])
      end
    end
  end
end
