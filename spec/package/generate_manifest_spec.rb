# frozen_string_literal: true

require "fileutils"
require "open3"
require "tmpdir"

load File.expand_path("../../script/generate_manifest", __dir__)

# Writes probe files into a throwaway Community-shaped tree.
class ManifestFixtureTree
  COMMUNITY_FILES = {
    "README.md" => "# fixture\n",
    "lib/aethor.rb" => "# lib\n",
    "vendor/interactor/flow.rb" => "# flow\n",
    "vendor/other/keep.rb" => "# keep\n",
  }.freeze
  DEPENDENCY_FILES = {
    "vendor/bundle/ruby/3.4.0/gems/foo/lib/foo.rb" => "# bundle\n",
    "vendor/cache/thor-1.5.0.gem" => "gem-bytes",
    "vendor/cache/notes.txt" => "cache-note\n",
  }.freeze

  def initialize(root)
    @root = root
  end

  def seed_community
    write_all(COMMUNITY_FILES)
  end

  def seed_dependency_dirs
    write_all(DEPENDENCY_FILES)
  end

  def write(relative, contents = "probe\n")
    path = File.join(@root, relative)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, contents)
  end

  private

  def write_all(files)
    files.each { |relative, contents| write(relative, contents) }
  end
end

RSpec.describe GenerateManifest do
  def community_root
    File.expand_path("../..", __dir__)
  end

  describe ".entries" do
    let(:fixture_root) { Dir.mktmpdir("aethor-generate-manifest-") }

    before do
      fixture = ManifestFixtureTree.new(fixture_root)
      fixture.seed_community
      fixture.seed_dependency_dirs
    end

    after do
      FileUtils.remove_entry(fixture_root) if File.directory?(fixture_root)
    end

    it "excludes files under vendor/bundle/" do
      expect(described_class.entries(fixture_root).grep(%r{\Avendor/bundle/})).to be_empty
    end

    it "excludes files under vendor/cache/" do
      expect(described_class.entries(fixture_root).grep(%r{\Avendor/cache/})).to be_empty
    end

    it "includes vendor/interactor/flow.rb" do
      expect(described_class.entries(fixture_root)).to include("vendor/interactor/flow.rb")
    end

    it "includes unrelated vendor content" do
      expect(described_class.entries(fixture_root)).to include("vendor/other/keep.rb")
    end

    it "keeps other include trees" do
      expect(described_class.entries(fixture_root)).to include("lib/aethor.rb", "README.md")
    end

    context "when dependency directories are added to a Community tree" do
      subject(:with_deps) { described_class.entries(bare_root) }

      let(:bare_root) { Dir.mktmpdir("aethor-generate-manifest-nodeps-") }
      let(:bare_fixture) { ManifestFixtureTree.new(bare_root) }

      let!(:baseline) do
        bare_fixture.seed_community
        described_class.entries(bare_root)
      end

      before do
        bare_fixture.write("vendor/bundle/ruby/3.4.0/gems/probe/lib/probe.rb")
        bare_fixture.write("vendor/cache/manifest-probe.txt")
      end

      after do
        FileUtils.remove_entry(bare_root) if File.directory?(bare_root)
      end

      it "is identical to the baseline" do
        expect(with_deps).to eq(baseline)
      end

      it "keeps vendored sources" do
        expect(with_deps).to include("vendor/interactor/flow.rb", "vendor/other/keep.rb")
      end

      it "excludes dependency prefixes" do
        expect(with_deps.grep(%r{\Avendor/(bundle|cache)/})).to be_empty
      end

      it "matches the entries of a tree that has dependency directories" do
        expect(described_class.entries(fixture_root)).to eq(baseline)
      end
    end
  end

  describe "Community checkout (read-only)" do
    let(:manifest_path) { File.join(community_root, "MANIFEST") }
    let(:manifest_lines) { File.read(manifest_path).split("\n").reject(&:empty?) }
    let(:entries) { described_class.entries(community_root) }

    it "matches the versioned MANIFEST entry list" do
      expect(entries).to eq(manifest_lines)
    end

    it "has the expected number of MANIFEST entries" do
      expect(manifest_lines.size).to eq(907)
    end

    it "excludes real vendor dependency prefixes" do
      expect(entries.grep(%r{\Avendor/(bundle|cache)/})).to be_empty
    end

    it "includes vendor/interactor/flow.rb" do
      expect(entries).to include("vendor/interactor/flow.rb")
    end
  end

  describe "script/generate_manifest --check" do
    let(:manifest) { File.join(community_root, "MANIFEST") }
    let!(:before_contents) { File.read(manifest) }

    let(:result) do
      Open3.capture2e(File.join(community_root, "script/generate_manifest"), "--check")
    end

    it "succeeds against the versioned MANIFEST" do
      expect(result.last).to be_success
    end

    it "reports the entry count" do
      expect(result.first).to include("MANIFEST OK entries=907")
    end

    it "does not rewrite the MANIFEST" do
      result
      expect(File.read(manifest)).to eq(before_contents)
    end
  end
end
