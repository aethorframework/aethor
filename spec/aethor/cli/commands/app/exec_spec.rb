# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::App::Exec do
  def exec_interactor = Aethor::Interactors::Commands::App::Exec

  def resolver = Aethor::Workspace::Apps::AppResolver

  before do
    allow(exec_interactor).to receive(:call).and_return(Interactor::Context.new)
    allow(resolver).to receive(:known?) { |name| name == "orders" }
    allow(resolver).to receive(:resolve_one) { |application: nil| [:ok, application || "cart"] }
  end

  it "runs in the named application" do
    described_class.start(%w[exec orders -- bin/rails db:migrate])
    expect(exec_interactor)
      .to have_received(:call)
      .with(hash_including(service: "orders", command: %w[bin/rails db:migrate]))
  end

  it "runs in the default application when no name leads the command" do
    described_class.start(%w[exec -- bundle exec rails db:migrate])
    expect(exec_interactor)
      .to have_received(:call)
      .with(hash_including(service: "cart", command: %w[bundle exec rails db:migrate]))
  end

  it "asks for a command" do
    expect { described_class.start(%w[exec]) }.to raise_error(SystemExit).and output(/Pass a command/).to_stderr
  end
end
