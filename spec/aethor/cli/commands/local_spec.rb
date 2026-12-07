# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Local do
  it "titles its help section Runtime" do
    expect(described_class.namespace_title).to eq("Runtime")
  end

  it "describes itself from the locale" do
    expect(described_class.namespace_description).to eq("Local runtime, reconcile and laptop profile")
  end

  it "is a help section, not a typed command" do
    expect(described_class.register_subcommand?).to be(false)
  end

  it "holds its commands in reading order" do
    expect(Aethor::Cli::PublicContract.paths_for("local")).to eq(%w[up down restart status logs rebuild profile plan])
  end

  it "lists them in the help catalog under its title" do
    expect { Aethor::Cli::Commands::Root::Help.call(Thor::Shell::Basic.new) }
      .to output(/Runtime:.*up.*down.*restart.*status.*logs.*rebuild.*profile.*plan/m).to_stdout
  end
end
