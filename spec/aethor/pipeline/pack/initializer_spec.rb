# frozen_string_literal: true

require "tmpdir"
require "aethor/pipeline/pack/initializer"

RSpec.describe Aethor::Pipeline::Pack::Initializer do
  let(:root) { Dir.mktmpdir("aethor-initializer") }
  let(:pack) { Aethor::Pipeline::Pack::Paths.pack_dir(root) }

  after do
    FileUtils.remove_entry(root)
  end

  describe ".eject" do
    before do
      FileUtils.mkdir_p(pack)
      FileUtils.cp(File.join(described_class.example_root, "workspace.yml"), pack)
    end

    it "writes the example profile a pack lacks" do
      expect(described_class.eject(root)).to eq(%w[profiles/minimal.yml])
    end

    it "writes it as the packaged example is" do
      described_class.eject(root)
      expect(File.read(File.join(pack, "profiles", "minimal.yml")))
        .to eq(File.read(File.join(described_class.example_root, "profiles", "minimal.yml")))
    end

    it "writes nothing the second time" do
      described_class.eject(root)
      expect(described_class.eject(root)).to be_empty
    end

    it "never overwrites a file of the pack" do
      FileUtils.mkdir_p(File.join(pack, "profiles"))
      File.write(File.join(pack, "profiles", "minimal.yml"), "mine\n")
      described_class.eject(root)
      expect(File.read(File.join(pack, "profiles", "minimal.yml"))).to eq("mine\n")
    end
  end
end
