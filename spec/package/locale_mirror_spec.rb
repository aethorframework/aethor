# frozen_string_literal: true

require "yaml"
require_relative "../support/locale_mirror"

RSpec.describe LocaleMirror do
  subject(:mirror) { described_class.new(REPO_ROOT) }

  let(:allowlist) { YAML.safe_load_file(File.join(REPO_ROOT, "dev/mirror_allowlist.yml")).fetch("shared_scopes") }

  it "has a lib file at the path of every locale file" do
    expect(mirror.orphan_dirs).to be_empty
  end

  it "has translations for every SCOPE a file declares" do
    expect(mirror.unknown_scopes).to be_empty
  end

  it "has a translation for every literal I18n.t key" do
    expect(mirror.unknown_literal_keys).to be_empty
  end

  it "writes counts with the one and other forms, never with (s)" do
    expect(mirror.marked_plurals).to be_empty
  end

  it "lets a file borrow another file's scope only when dev/mirror_allowlist.yml says so" do
    expect(mirror.borrowed_scopes - allowlist.keys).to be_empty
  end

  it "lists only files that still borrow a scope" do
    expect(allowlist.keys - mirror.borrowed_scopes).to be_empty
  end

  it "gives a reason for each borrowed scope" do
    expect(allowlist.values.map(&:to_s).reject { |reason| reason.strip.length > 10 }).to be_empty
  end

  context "when a checkout breaks the mirror" do
    subject(:mirror) { described_class.new(root) }

    let(:root) { Dir.mktmpdir("locale-mirror") }

    def write(path, text)
      target = File.join(root, path)
      FileUtils.mkdir_p(File.dirname(target))
      File.write(target, text)
    end

    before do
      write("config/locales/steps/gone/en.yml", "en:\n  steps:\n    gone:\n      hello: Hello\n")
      write("lib/aethor/steps/talks.rb", "SCOPE = \"steps.nothing\"\nI18n.t(\"steps.nothing.at_all\")\n")
      write("lib/aethor/steps/borrows.rb", "SCOPE = \"steps.gone\"\n")
    end

    after do
      FileUtils.remove_entry(root)
    end

    it "reports a locale file with no lib file" do
      expect(mirror.orphan_dirs).to eq(["steps/gone"])
    end

    it "reports a scope with no translations" do
      expect(mirror.unknown_scopes).to include("lib/aethor/steps/talks.rb: steps.nothing")
    end

    it "reports a literal key with no translation" do
      expect(mirror.unknown_literal_keys).to eq(["lib/aethor/steps/talks.rb: steps.nothing.at_all"])
    end

    it "reports a file that uses a scope that is not its path" do
      expect(mirror.borrowed_scopes).to eq(["lib/aethor/steps/borrows.rb", "lib/aethor/steps/talks.rb"])
    end
  end
end
