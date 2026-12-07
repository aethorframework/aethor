# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Workspace::Sync do
  def sync = Aethor::Interactors::Commands::Workspace::Sync

  before do
    allow(sync).to receive(:call).and_return(Interactor::Context.new)
  end

  context "when syncing" do
    it "runs the sync interactor" do
      described_class.start(%w[sync])
      expect(sync).to have_received(:call)
    end

    it "is not fresh by default" do
      described_class.start(%w[sync])
      expect(sync).to have_received(:call).with(hash_including(options: hash_including("fresh" => false)))
    end

    it "passes --fresh and --yes through the options" do
      described_class.start(%w[sync --fresh --yes])
      expect(sync).to have_received(:call)
        .with(hash_including(options: hash_including("fresh" => true, "yes" => true)))
    end
  end

  context "when the sync fails" do
    let(:failed) do
      Interactor::Context.new(error: "clone failed").tap do |context|
        context.fail!
      rescue Interactor::Failure
        nil
      end
    end

    before do
      allow(sync).to receive(:call).and_return(failed)
    end

    it "exits with the sync error" do
      expect { described_class.start(%w[sync]) }.to raise_error(SystemExit).and output(/clone failed/).to_stderr
    end
  end
end
