# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Local::Up do
  def up = Aethor::Interactors::Commands::Local::Up

  before do
    allow(up).to receive(:call).and_return(Interactor::Context.new)
    allow(Aethor::Workspace::Apps::AppResolver)
      .to receive(:resolve) { |application:, **| application ? [:ok, application] : :outside }
    allow(Aethor::Host::TlsCaGuidance).to receive(:consent_needed?).and_return(false)
    allow(Aethor::Adapters::Runtime::Docker::DockerEngine).to receive(:consent_needed?).and_return(false)
  end

  context "when starting the whole stack" do
    it "runs up for no application, with the local reconcile target" do
      described_class.start(%w[up])
      expect(up).to have_received(:call).with(hash_including(service: nil, configuration: "local"))
    end
  end

  context "when starting one application" do
    it "runs up for that application" do
      described_class.start(%w[up cart])
      expect(up).to have_received(:call).with(hash_including(service: "cart"))
    end
  end

  context "when starting a capability the stack runs" do
    it "runs up for its Compose service" do
      allow(Aethor::Workspace::Apps::NodeResolver)
        .to receive(:resolve).with(name: "database").and_return([:ok, "postgres"])
      described_class.start(%w[up database])
      expect(up).to have_received(:call).with(hash_including(service: "postgres"))
    end
  end

  context "when no consent is needed" do
    it "neither installs the CA nor starts the engine" do
      described_class.start(%w[up])
      expect(up).to have_received(:call).with(hash_including(install_ca: false, start_engine: false))
    end
  end

  context "when the stack does not start" do
    let(:failed) do
      Interactor::Context.new(error: "unable to start").tap do |context|
        context.fail!
      rescue Interactor::Failure
        nil
      end
    end

    before do
      allow(up).to receive(:call).and_return(failed)
    end

    it "exits with the start error" do
      expect { described_class.start(%w[up]) }.to raise_error(SystemExit).and output(/unable to start/).to_stderr
    end
  end
end
