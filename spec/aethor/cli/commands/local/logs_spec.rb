# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Local::Logs do
  def logs = Aethor::Interactors::Commands::Local::Logs

  before do
    allow(logs).to receive(:call).and_return(Interactor::Context.new)
    allow(Aethor::Workspace::Apps::AppResolver).to receive(:resolve) { |application:, **| [:ok, application] }
  end

  it "shows the logs of every service when no application is named" do
    described_class.start(%w[logs])
    expect(logs).to have_received(:call).with(hash_including(service: nil))
  end

  it "shows the logs of the named application" do
    described_class.start(%w[logs cart])
    expect(logs).to have_received(:call).with(hash_including(service: "cart"))
  end

  it "shows the logs of a capability the stack runs" do
    allow(Aethor::Workspace::Apps::NodeResolver)
      .to receive(:resolve).with(name: "database").and_return([:ok, "postgres"])
    described_class.start(%w[logs database])
    expect(logs).to have_received(:call).with(hash_including(service: "postgres"))
  end

  it "follows the logs by default" do
    described_class.start(%w[logs])
    expect(logs).to have_received(:call).with(hash_including(follow: true))
  end

  it "prints a snapshot with --no-follow" do
    described_class.start(%w[logs --no-follow])
    expect(logs).to have_received(:call).with(hash_including(follow: false))
  end
end
