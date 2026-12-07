# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Root::SelfUpdate do
  it "is registered under its Thor-safe name" do
    expect(Aethor::CLI.subcommand_classes["self_update"]).to be(described_class)
  end

  it "maps the public hyphenated name to it" do
    expect(Aethor::CLI.map["self-update"]).to eq(:self_update)
  end

  it "declares the --check option" do
    expect(described_class.all_commands.fetch("self_update").options).to have_key(:check)
  end

  it "passes --check to the interactor" do
    allow(Aethor::Interactors::Commands::Root::SelfUpdate).to receive(:call).and_return(Interactor::Context.new)
    described_class.start(%w[--check])
    expect(Aethor::Interactors::Commands::Root::SelfUpdate).to have_received(:call).with(hash_including(check: true))
  end
end
