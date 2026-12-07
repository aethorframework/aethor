# frozen_string_literal: true

require "tmpdir"
require_relative "../support/layout_directories"

RSpec.describe LayoutDirectories do
  subject(:layout) { described_class.new(REPO_ROOT) }

  it "has only the top-level entries of the layout" do
    expect(layout.unexpected_top_level).to be_empty
  end

  it "has a README in every directory of lib/aethor" do
    expect(layout.missing_readmes).to be_empty
  end

  context "when a checkout breaks the layout" do
    subject(:layout) { described_class.new(root) }

    let(:root) { Dir.mktmpdir("layout-directories") }
    let(:without) { %w[lib/aethor/cli/commands lib/aethor/helpers lib/aethor/pipeline lib/aethor/pipeline/rendering] }

    def write(path)
      target = File.join(root, path)
      FileUtils.mkdir_p(File.dirname(target))
      File.write(target, "")
    end

    before do
      %w[
        lib/aethor/README.md
        lib/aethor/cli/README.md
        lib/aethor/cli/commands/up.rb
        lib/aethor/helpers/tool.rb
        lib/aethor/pipeline/rendering/templates/fonts/font.woff2
      ].each { |path| write(path) }
    end

    after do
      FileUtils.remove_entry(root)
    end

    it "reports a top-level directory the layout does not name" do
      expect(layout.unexpected_top_level).to eq(["helpers"])
    end

    it "reports the directories without a README, but not the template assets" do
      expect(layout.missing_readmes).to eq(without)
    end
  end
end
