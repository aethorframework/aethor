# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Doctor::NextStep do
  it "takes a blank purpose for none" do
    expect(described_class.new(action: "aethor sync", purpose: " ").purpose).to be_nil
  end

  describe ".coerce" do
    it "makes a step of a string" do
      expect(described_class.coerce(" aethor up ")).to eq(described_class.new(action: "aethor up"))
    end

    it "drops a blank string" do
      expect(described_class.coerce("  ")).to be_nil
    end

    it "keeps a step" do
      step = described_class.new(action: "aethor sync", purpose: "links the skills")
      expect(described_class.coerce(step)).to be(step)
    end
  end
end
