# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Local::Plan do
  def plan = Aethor::Interactors::Commands::Local::Plan

  before do
    allow(plan).to receive(:call).and_return(Interactor::Context.new)
  end

  it "plans the local configuration" do
    described_class.start(%w[plan])
    expect(plan).to have_received(:call).with(hash_including(configuration: "local", instance: nil))
  end

  it "passes the chosen profile" do
    described_class.start(%w[plan --profile minimal])
    expect(plan).to have_received(:call).with(hash_including(profile: "minimal"))
  end

  it "leaves the profile unset by default" do
    described_class.start(%w[plan])
    expect(plan).to have_received(:call).with(hash_including(profile: nil))
  end
end
