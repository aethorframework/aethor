# frozen_string_literal: true

require "aethor/interactors/steps/profile/select"

RSpec.describe Aethor::Interactors::Steps::Profile::Select do
  let(:consent) { instance_double(Aethor::Cli::Consent, profile: "minimal") }
  let(:options) { {} }
  let(:stored) { nil }
  let(:shell) { RecordingShell.new }
  let(:result) { described_class.call(consent:, options:, shell:) }

  def persist = Aethor::Interactors::Steps::Profile::Persist

  before do
    allow(persist).to receive(:call!)
    allow(Aethor::Pipeline::ProductRoot).to receive(:require_pack!).and_return("/work/product")
    allow(Aethor::Pipeline::Pack::ActiveProfile).to receive(:local_name).and_return(stored)
    allow(described_class::ChoiceSet)
      .to receive(:for_pack)
      .and_return(described_class::ChoiceSet.new(names: %w[default minimal], default: "default"))
  end

  context "with --profile" do
    let(:options) { { profile: "tiny" } }

    it "persists that profile without asking" do
      result
      expect(persist).to have_received(:call!).with(having_attributes(profile: "tiny"))
    end
  end

  context "with a stored profile" do
    let(:stored) { "minimal" }

    it "keeps it" do
      result
      expect(persist).not_to have_received(:call!)
    end

    it "names it" do
      result
      expect(shell.lines).to eq(["          ok  Using profile minimal"])
    end
  end

  context "without a stored profile" do
    it "persists the profile the user chose" do
      result
      expect(persist).to have_received(:call!).with(having_attributes(profile: "minimal"))
    end
  end

  context "when the user cancels the choice" do
    let(:consent) { instance_double(Aethor::Cli::Consent, profile: "") }

    it "halts init" do
      expect(result).to have_attributes(halted: true)
    end
  end

  context "when the pack is invalid" do
    before do
      allow(Aethor::Pipeline::ProductRoot)
        .to receive(:require_pack!)
        .and_raise(Aethor::Pipeline::Pack::ValidationError, ["pack missing"])
    end

    it "fails with the validation message" do
      expect(result.error).to include("pack missing")
    end
  end

  describe "ChoiceSet#automatic" do
    def automatic(names) = described_class::ChoiceSet.new(names:, default: "default").automatic

    it "takes the default when the pack has one" do
      expect(automatic(%w[default minimal])).to eq("default")
    end

    it "takes the only profile when there is no default" do
      expect(automatic(%w[minimal])).to eq("minimal")
    end

    it "takes the default when the pack has no profiles" do
      expect(automatic([])).to eq("default")
    end

    it "leaves the choice to the user among several, with no default" do
      expect(automatic(%w[full minimal])).to be_nil
    end
  end
end
