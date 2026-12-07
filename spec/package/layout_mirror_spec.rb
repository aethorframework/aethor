# frozen_string_literal: true

require "yaml"
require_relative "../support/layout_mirror"

RSpec.describe LayoutMirror do
  subject(:mirror) { described_class.new(REPO_ROOT) }

  let(:unmirrored) { YAML.safe_load_file(File.join(REPO_ROOT, "dev/mirror_allowlist.yml")).fetch("unmirrored") }

  it "has a lib file at the path of every spec" do
    expect(mirror.orphan_specs).to be_empty
  end

  it "has a spec for every command, interactor, adapter and stage engine" do
    expect(mirror.strict_unmirrored).to be_empty
  end

  it "has a spec for every other lib file, except those dev/mirror_allowlist.yml lists" do
    expect(mirror.other_unmirrored - unmirrored).to be_empty
  end

  it "lists in dev/mirror_allowlist.yml only files that exist and still have no spec" do
    expect(unmirrored - mirror.other_unmirrored).to be_empty
  end

  it "lists each file once, in order" do
    expect(unmirrored).to eq(unmirrored.uniq.sort)
  end

  context "when a checkout breaks the mirror" do
    subject(:mirror) { described_class.new(root) }

    let(:root) { Dir.mktmpdir("layout-mirror") }

    def write(path)
      target = File.join(root, path)
      FileUtils.mkdir_p(File.dirname(target))
      File.write(target, "")
    end

    before do
      %w[
        lib/aethor/cli/commands/local/up.rb
        lib/aethor/platform/lock/engine.rb
        lib/aethor/helpers/tool.rb
        lib/aethor/helpers/mirrored.rb
        spec/aethor/helpers/mirrored_spec.rb
        spec/aethor/helpers/gone_spec.rb
      ].each { |path| write(path) }
    end

    after do
      FileUtils.remove_entry(root)
    end

    it "reports a spec whose lib file is gone" do
      expect(mirror.orphan_specs).to eq(["spec/aethor/helpers/gone_spec.rb"])
    end

    it "reports a command and an engine with no spec" do
      expect(mirror.strict_unmirrored)
        .to eq(%w[lib/aethor/cli/commands/local/up.rb lib/aethor/platform/lock/engine.rb])
    end

    it "reports any other lib file with no spec" do
      expect(mirror.other_unmirrored).to eq(["lib/aethor/helpers/tool.rb"])
    end
  end
end
