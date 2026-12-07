# frozen_string_literal: true

require "tmpdir"

RSpec.describe Aethor::Workspace::Skills::SkillsSource do
  subject(:source) { described_class.new(env:, xdg:) }

  let(:root) { Dir.mktmpdir("aethor-skills-source-") }
  let(:upstream) { SkillsRepository.new(File.join(root, "upstream")).commit("README.md", "skills\n") }
  let(:env) { { "AETHOR_SKILLS_URL" => upstream.path } }
  let(:xdg) { Aethor::Support::XdgHome.new(env: { "XDG_DATA_HOME" => File.join(root, "data") }) }

  after do
    FileUtils.remove_entry(root)
  end

  it "keeps the copy under the data directory" do
    expect(source.path).to eq(File.join(root, "data", "aethor", "skills"))
  end

  it "is off without AETHOR_SKILLS_URL" do
    expect(described_class.new(env: {}, xdg:)).not_to be_enabled
  end

  it "is off when AETHOR_SKILLS_URL is blank" do
    expect(described_class.new(env: { "AETHOR_SKILLS_URL" => " " }, xdg:)).not_to be_enabled
  end

  it "is on with AETHOR_SKILLS_URL" do
    expect(source).to be_enabled
  end

  it "uses AETHOR_SKILLS_URL when set" do
    expect(source.url).to eq(upstream.path)
  end

  it "does not create anything when only asked for the path" do
    source.path
    expect(File).not_to exist(File.join(root, "data"))
  end

  it "clones the source when no copy exists" do
    expect(source.ensure_present.status).to eq(:cloned)
  end

  it "places the source files in the copy" do
    source.ensure_present
    expect(File.read(File.join(source.path, "README.md"))).to eq("skills\n")
  end

  it "fast-forwards an existing copy" do
    source.ensure_present
    upstream.commit("NEW.md", "new\n")
    expect(source.ensure_present.status).to eq(:updated)
  end

  it "brings new upstream files into the copy" do
    source.ensure_present
    upstream.commit("NEW.md", "new\n")
    source.ensure_present
    expect(File).to exist(File.join(source.path, "NEW.md"))
  end

  context "when the source disappears after the first clone" do
    before do
      source.ensure_present
      FileUtils.rm_rf(upstream.path)
    end

    it "keeps using the existing copy" do
      expect(source.ensure_present.status).to eq(:stale)
    end

    it "is still available" do
      expect(source.ensure_present).to be_available
    end
  end

  context "when there is no copy and no source" do
    let(:env) { { "AETHOR_SKILLS_URL" => File.join(root, "missing") } }

    it "is unavailable" do
      expect(source.ensure_present).not_to be_available
    end
  end
end
