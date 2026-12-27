# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Workspace do
  it "titles its help section Workspace" do
    expect(described_class.namespace_title).to eq("Workspace")
  end

  it "describes itself from the locale" do
    expect(described_class.namespace_description).to eq("Manage the product workspace pack lifecycle")
  end

  it "is a help section, not a typed command" do
    expect(described_class.register_subcommand?).to be(false)
  end

  it "holds its commands in reading order" do
    expect(Aethor::Cli::PublicContract.paths_for("workspace")).to eq(%w[init add remove sync migrate])
  end

  it "lists them in the help catalog under its title" do
    expect { Aethor::Cli::Commands::Root::Help.call(Thor::Shell::Basic.new) }
      .to output(/Workspace:.*init.*add.*remove.*sync/m).to_stdout
  end
end
