# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Local::Profile do
  def profile = Aethor::Interactors::Commands::Local::Profile

  before do
    allow(profile).to receive(:call).and_return(Interactor::Context.new)
  end

  context "without a name" do
    it "runs profile with no name" do
      described_class.start(%w[profile])
      expect(profile).to have_received(:call).with(hash_including(profile: ""))
    end
  end

  context "with a name" do
    it "runs profile with that name, stripped" do
      described_class.start(["profile", " minimal "])
      expect(profile).to have_received(:call).with(hash_including(profile: "minimal"))
    end
  end
end
