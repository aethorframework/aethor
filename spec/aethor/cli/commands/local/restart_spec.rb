# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Local::Restart do
  def restart = Aethor::Interactors::Commands::Local::Restart

  before do
    allow(restart).to receive(:call).and_return(Interactor::Context.new)
    allow(Aethor::Workspace::Apps::AppResolver)
      .to receive(:resolve) { |application:, **| application ? [:ok, application] : :outside }
  end

  it "restarts the whole stack outside an application checkout" do
    described_class.start(%w[restart])
    expect(restart).to have_received(:call).with(hash_including(service: nil))
  end

  it "restarts the named application" do
    described_class.start(%w[restart cart])
    expect(restart).to have_received(:call).with(hash_including(service: "cart"))
  end

  it "restarts a capability the stack runs" do
    allow(Aethor::Workspace::Apps::NodeResolver)
      .to receive(:resolve).with(name: "database").and_return([:ok, "postgres"])
    described_class.start(%w[restart database])
    expect(restart).to have_received(:call).with(hash_including(service: "postgres"))
  end

  context "when the restart fails with an error" do
    let(:failed) do
      Interactor::Context.new(error: "unable to restart").tap do |context|
        context.fail!
      rescue Interactor::Failure
        nil
      end
    end

    before do
      allow(restart).to receive(:call).and_return(failed)
    end

    it "exits with the restart error" do
      expect { described_class.start(%w[restart]) }
        .to raise_error(SystemExit).and output(/unable to restart/).to_stderr
    end
  end
end
