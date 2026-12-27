# frozen_string_literal: true

require "aethor/pipeline/pack/profile_selection"

RSpec.describe Aethor::Pipeline::Pack::ProfileSelection do
  include TmpRoot

  describe ".read" do
    context "without a stored selection" do
      it { expect(described_class.read(root)).to be_nil }
    end

    context "with a blank file" do
      before do
        FileUtils.mkdir_p(File.join(root, ".aethor", "state"))
        File.write(File.join(root, ".aethor", "state", "profile"), "\n")
      end

      it { expect(described_class.read(root)).to be_nil }
    end
  end

  describe ".write" do
    it "stores the name the next read returns" do
      described_class.write(root, "minimal")
      expect(described_class.read(root)).to eq("minimal")
    end
  end
end
