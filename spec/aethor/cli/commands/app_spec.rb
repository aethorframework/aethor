# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::App do
  it "titles its help section Applications" do
    expect(described_class.namespace_title).to eq("Applications")
  end

  it "describes itself from the locale" do
    expect(described_class.namespace_description).to eq("Interactive operations on a single application")
  end

  it "is a help section, not a typed command" do
    expect(described_class.register_subcommand?).to be(false)
  end

  it "holds its commands in reading order" do
    expect(Aethor::Cli::PublicContract.paths_for("app")).to eq(%w[shell exec test debug])
  end

  it "lists them in the help catalog under its title" do
    expect { Aethor::Cli::Commands::Root::Help.call(Thor::Shell::Basic.new) }
      .to output(/Applications:.*shell.*exec.*test.*debug/m).to_stdout
  end
end
