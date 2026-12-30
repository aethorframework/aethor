# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Local::Down do
  def down = Aethor::Interactors::Commands::Local::Down

  before do
    allow(down).to receive(:call).and_return(Interactor::Context.new)
    allow(Aethor::Workspace::Apps::AppResolver)
      .to receive(:resolve) { |application:, **| application ? [:ok, application] : :outside }
  end

  it "stops the whole stack outside an application checkout" do
    described_class.start(%w[down])
    expect(down).to have_received(:call).with(hash_including(service: nil))
  end

  it "stops the named application" do
    described_class.start(%w[down cart])
    expect(down).to have_received(:call).with(hash_including(service: "cart"))
  end

  it "stops a capability the stack runs" do
    allow(Aethor::Workspace::Apps::NodeResolver).to receive(:resolve).with(name: "redis").and_return([:ok, "redis"])
    described_class.start(%w[down redis])
    expect(down).to have_received(:call).with(hash_including(service: "redis"))
  end

  it "passes --remove to the interactor" do
    described_class.start(%w[down --remove])
    expect(down).to have_received(:call).with(hash_including(options: hash_including("remove" => true)))
  end

  context "when the application is unknown" do
    before do
      allow(Aethor::Workspace::Apps::AppResolver).to receive_messages(resolve: :unknown, names: %w[cart])
      allow(Aethor::Workspace::Apps::NodeResolver).to receive_messages(resolve: :unknown, services: %w[redis])
    end

    it "exits with the application error" do
      expect { described_class.start(%w[down nope]) }.to raise_error(SystemExit).and output(/nope/).to_stderr
    end
  end
end
