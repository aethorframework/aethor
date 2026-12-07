# frozen_string_literal: true

require "tmpdir"

RSpec.describe ForbiddenTerms do
  subject(:scanner) { described_class.new(repository_root) }

  let(:repository_root) { File.expand_path("../..", __dir__) }

  describe "the repository" do
    it "contains no forbidden term in its public files" do
      expect(scanner.hits.map(&:to_s)).to eq([])
    end

    it "scans the packaged files" do
      expect(scanner.files).to include("lib/aethor/extensions.rb", "aethor.gemspec")
    end

    it "scans the tracked specs, scripts and workflows" do
      expect(scanner.files).to include("spec/package/generate_manifest_spec.rb", "script/installed_gem_acceptance")
    end

    it "does not scan the gate's own files" do
      expect(scanner.files).not_to include(*described_class::Scope::GATE_FILES)
    end

    it "scans the documentation files" do
      expect(scanner.files).to include("README.md", "CHANGELOG.md", "CONTRIBUTING.md", "AGENTS.md")
    end

    it "scans the documents under docs/" do
      expect(scanner.files).to include("docs/architecture.md")
    end
  end

  describe "with a fixture repository" do
    subject(:fixture_scanner) { described_class.new(root) }

    let(:root) { Dir.mktmpdir("aethor-forbidden-terms-") }

    def write(path, content)
      File.write(File.join(root, path), content)
    end

    before do
      write("MANIFEST", "lib.rb\nREADME.md\n")
      write("lib.rb", "# clean\n# uses the opentofu tool\n")
      write("README.md", "Works with Pro.\n")
    end

    after do
      FileUtils.remove_entry(root)
    end

    it "reports each hit as file:line" do
      expect(fixture_scanner.hits.map(&:to_s)).to eq(["lib.rb:2: opentofu"])
    end

    it "allows the bare word in documentation files" do
      expect(fixture_scanner.patterns_for("README.md")).not_to include(described_class::Patterns::BARE_WORD)
    end

    it "allows the bare word under docs/" do
      expect(fixture_scanner.patterns_for("docs/architecture.md")).not_to include(described_class::Patterns::BARE_WORD)
    end

    it "checks the bare word in other files" do
      expect(fixture_scanner.patterns_for("lib.rb")).to include(described_class::Patterns::BARE_WORD)
    end

    it "has no extra patterns when the optional file is absent" do
      expect(fixture_scanner.extra_patterns).to eq([])
    end

    it "reads extra patterns and skips comments" do
      write(".forbidden_terms", "# private list\nsecret_word # trailing\n\n")
      expect(fixture_scanner.extra_patterns).to eq([/secret_word/i])
    end

    it "reports hits of the extra patterns" do
      write(".forbidden_terms", "clean\n")
      expect(fixture_scanner.hits.map(&:to_s)).to include("lib.rb:1: clean")
    end
  end
end
