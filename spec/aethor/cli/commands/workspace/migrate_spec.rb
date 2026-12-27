# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Workspace::Migrate do
  def migrate = Aethor::Interactors::Commands::Workspace::Migrate

  before do
    allow(migrate).to receive(:call).and_return(Interactor::Context.new)
  end

  it "runs the migration" do
    described_class.start(%w[migrate])
    expect(migrate).to have_received(:call).with(hash_including(options: hash_including("dry_run" => false)))
  end

  context "with --dry-run" do
    it "asks for the plan only" do
      described_class.start(%w[migrate --dry-run])
      expect(migrate).to have_received(:call).with(hash_including(options: hash_including("dry_run" => true)))
    end
  end
end
