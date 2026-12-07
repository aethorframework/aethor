# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Local::Rebuild do
  def rebuild = Aethor::Interactors::Commands::Local::Rebuild

  before do
    allow(rebuild).to receive(:call).and_return(Interactor::Context.new)
    allow(Aethor::Workspace::Apps::AppResolver).to receive(:resolve_one) { |application:| [:ok, application || "web"] }
  end

  it "rebuilds the named application" do
    described_class.start(%w[rebuild cart])
    expect(rebuild).to have_received(:call).with(hash_including(service: "cart"))
  end

  it "rebuilds the application the resolver picks when none is named" do
    described_class.start(%w[rebuild])
    expect(rebuild).to have_received(:call).with(hash_including(service: "web"))
  end

  context "when no application can be chosen" do
    before do
      allow(Aethor::Workspace::Apps::AppResolver).to receive_messages(resolve_one: :ambiguous, names: %w[cart web])
    end

    it "exits with the application error" do
      expect { described_class.start(%w[rebuild]) }.to raise_error(SystemExit).and output(/cart, web/).to_stderr
    end
  end
end
