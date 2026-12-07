# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Local::Status do
  def status = Aethor::Interactors::Commands::Local::Status

  before do
    allow(status).to receive(:call).and_return(Interactor::Context.new)
  end

  context "without an application" do
    it "runs status for the whole stack, with the local reconcile target" do
      described_class.start(%w[status])
      expect(status).to have_received(:call).with(hash_including(service: nil, configuration: "local"))
    end
  end

  context "with -v" do
    it "passes the verbose flag on" do
      described_class.start(%w[status -v])
      expect(status).to have_received(:call).with(hash_including(options: hash_including(verbose: true)))
    end
  end

  context "with one application" do
    before do
      allow(Aethor::Workspace::Apps::AppResolver).to receive(:resolve_one).and_return([:ok, "cart"])
    end

    it "runs status for that application" do
      described_class.start(%w[status cart])
      expect(status).to have_received(:call).with(hash_including(service: "cart"))
    end
  end
end
