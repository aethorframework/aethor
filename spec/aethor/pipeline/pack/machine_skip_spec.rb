# frozen_string_literal: true

require "aethor/pipeline/pack/machine_skip"

RSpec.describe Aethor::Pipeline::Pack::MachineSkip do
  include TmpRoot

  describe ".read" do
    context "without the file" do
      it { expect(described_class.read(root)).to be_empty }
    end
  end

  describe ".add" do
    before do
      described_class.add(root, %w[pay])
    end

    it "keeps the names already there" do
      expect(described_class.add(root, %w[cart pay])).to eq(%w[pay cart])
    end

    it "stores them for the next read" do
      expect(described_class.read(root)).to eq(%w[pay])
    end
  end
end
