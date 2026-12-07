# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Doctor::Repair do
  describe ".sorted" do
    it "keeps each known repair once, in the order the fix applies them" do
      expect(described_class.sorted(%i[trust_ca install_tools unknown trust_ca]))
        .to eq(%i[install_tools trust_ca])
    end
  end

  describe ".purposes" do
    it "joins what several repairs do as one clause" do
      expect(described_class.purposes(%i[install_tools start_engine write_lock]))
        .to eq("installs the missing host tools, starts the container engine and writes aethor.lock")
    end

    it "says what one repair does" do
      expect(described_class.purposes(%i[trust_ca])).to eq("trusts the local HTTPS CA")
    end
  end

  it "describes every repair for the list the fix asks about" do
    expect(described_class::ORDER.map { |repair| described_class.description(repair) }).to all(match(/\A[A-Z]/))
  end
end
