# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require "aethor/workspace/skills/skills_link"

RSpec.describe Aethor::Workspace::Skills::SkillsLink do
  subject(:status) { described_class.new(app_root:, target:).call }

  let(:root) { Dir.mktmpdir("aethor-skills-link-") }
  let(:app_root) { File.join(root, "app").tap { |path| FileUtils.mkdir_p(path) } }
  let(:target) { File.join(root, "skills").tap { |path| FileUtils.mkdir_p(path) } }
  let(:link) { File.join(app_root, ".agents", "skills") }

  after do
    FileUtils.remove_entry(root)
  end

  context "when nothing is there" do
    it { is_expected.to eq(:changed) }

    it "links the path to the copy" do
      status
      expect(File.readlink(link)).to eq(target)
    end
  end

  context "when the link already points at the copy" do
    before do
      FileUtils.mkdir_p(File.dirname(link))
      FileUtils.ln_s(target, link)
    end

    it { is_expected.to eq(:skipped) }
  end

  context "when a link points elsewhere" do
    before do
      FileUtils.mkdir_p(File.dirname(link))
      FileUtils.ln_s(root, link)
    end

    it "points it at the copy" do
      status
      expect(File.readlink(link)).to eq(target)
    end
  end

  context "when a file is in the way" do
    before do
      FileUtils.mkdir_p(File.dirname(link))
      File.write(link, "old")
    end

    it "replaces it with the link" do
      status
      expect(File).to be_symlink(link)
    end
  end

  context "when an empty directory is in the way" do
    before do
      FileUtils.mkdir_p(link)
    end

    it "replaces it with the link" do
      status
      expect(File).to be_symlink(link)
    end
  end

  context "when a nonempty directory is in the way" do
    before do
      FileUtils.mkdir_p(link)
      File.write(File.join(link, "mine.md"), "kept")
    end

    it { is_expected.to eq(:unsafe) }

    it "leaves the directory alone" do
      status
      expect(File.read(File.join(link, "mine.md"))).to eq("kept")
    end
  end

  context "when the copy does not exist" do
    let(:target) { File.join(root, "missing") }

    it { is_expected.to eq(:missing_source) }

    it "creates nothing" do
      status
      expect(File).not_to exist(File.dirname(link))
    end
  end
end
