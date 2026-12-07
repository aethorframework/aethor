# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Root do
  it "titles its help section General" do
    expect(described_class.namespace_title).to eq("General")
  end

  it "describes itself from the locale" do
    expect(described_class.namespace_description).to eq("Doctor, help, and install lifecycle (implode / self-update)")
  end

  it "is a help section, not a typed command" do
    expect(described_class.register_subcommand?).to be(false)
  end

  it "holds its commands in reading order" do
    expect(Aethor::Cli::PublicContract.paths_for("root")).to eq(%w[doctor help self-update implode])
  end

  it "lists them in the help catalog under its title" do
    expect { Aethor::Cli::Commands::Root::Help.call(Thor::Shell::Basic.new) }
      .to output(/General:.*doctor.*help.*self-update.*implode/m).to_stdout
  end
end
