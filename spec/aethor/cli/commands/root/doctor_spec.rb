# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Root::Doctor do
  def doctor = Aethor::Interactors::Commands::Root::Doctor

  before do
    allow(doctor).to receive(:call).and_return(Interactor::Context.new)
  end

  it "runs the report only by default" do
    described_class.start(%w[doctor])
    expect(doctor).to have_received(:call).with(hash_including(fix: false))
  end

  it "asks for the workstation repair with --fix" do
    described_class.start(%w[doctor --fix])
    expect(doctor).to have_received(:call).with(hash_including(fix: true))
  end

  context "when the report fails" do
    let(:failed) do
      Interactor::Context.new(error: "unhealthy").tap do |context|
        context.fail!
      rescue Interactor::Failure
        nil
      end
    end

    before do
      allow(doctor).to receive(:call).and_return(failed)
    end

    it "exits with the error" do
      expect { described_class.start(%w[doctor]) }.to raise_error(SystemExit).and output(/unhealthy/).to_stderr
    end
  end
end
