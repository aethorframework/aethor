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

  context "with the name of an extension's target" do
    let(:target) { Struct.new(:name, :report).new("docs", nil) }

    before do
      allow(Aethor::Workspace::Apps::AppResolver).to receive(:known?).with("docs").and_return(false)
      allow(Aethor::Extensions).to receive(:target).with("docs").and_return(target)
      allow(Aethor::Interactors::Steps::Targets::Rebuild).to receive(:call).and_return(Interactor::Context.new)
    end

    it "rebuilds the target" do
      described_class.start(%w[rebuild docs])
      expect(Aethor::Interactors::Steps::Targets::Rebuild)
        .to have_received(:call)
        .with(hash_including(target:))
    end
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
