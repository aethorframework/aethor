# frozen_string_literal: true

require "aethor/cli/target_lookup"

RSpec.describe Aethor::Cli::TargetLookup do
  let(:target) { Struct.new(:name, :report).new("docs", nil) }

  before do
    allow(Aethor::Workspace::Apps::AppResolver).to receive(:known?).and_return(false)
    allow(Aethor::Extensions).to receive(:target).with("docs").and_return(target)
  end

  describe ".find" do
    it "finds the target the name names" do
      expect(described_class.find("docs")).to be(target)
    end

    it "finds none for no name" do
      expect(described_class.find(nil)).to be_nil
    end

    it "reads no service for a name no target has" do
      allow(Aethor::Extensions).to receive(:target).with("cart").and_return(nil)
      described_class.find("cart")
      expect(Aethor::Workspace::Apps::AppResolver).not_to have_received(:known?)
    end

    context "with a service of the same name" do
      before do
        allow(Aethor::Workspace::Apps::AppResolver).to receive(:known?).with("docs").and_return(true)
      end

      it "leaves it to the service" do
        expect(described_class.find("docs")).to be_nil
      end
    end
  end
end
