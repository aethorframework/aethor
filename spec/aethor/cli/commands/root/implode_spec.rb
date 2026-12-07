# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Root::Implode do
  let(:prompt) { instance_double(TTY::Prompt, yes?: true) }

  def implode = Aethor::Interactors::Commands::Root::Implode

  before do
    allow(TTY::Prompt).to receive(:new).and_return(prompt)
    allow(implode).to receive(:call).and_return(Interactor::Context.new)
  end

  it "runs implode with the prompt and a consent gate" do
    described_class.start(%w[implode])
    expect(implode)
      .to have_received(:call)
      .with(hash_including(prompt:, consent: an_instance_of(Aethor::Cli::Consent)))
  end

  it "passes --force on to the interactor options" do
    described_class.start(%w[implode --force])
    expect(implode).to have_received(:call).with(hash_including(options: hash_including(force: true)))
  end

  it "does not force by default" do
    described_class.start(%w[implode])
    expect(implode).to have_received(:call).with(hash_including(options: hash_including(force: false)))
  end

  context "when the teardown fails" do
    let(:failed) do
      Interactor::Context.new(error: "cannot remove").tap do |context|
        context.fail!
      rescue Interactor::Failure
        nil
      end
    end

    before do
      allow(implode).to receive(:call).and_return(failed)
    end

    it "exits with the error" do
      expect { described_class.start(%w[implode]) }.to raise_error(SystemExit).and output(/cannot remove/).to_stderr
    end
  end
end
