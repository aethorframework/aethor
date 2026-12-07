# frozen_string_literal: true

# The Community CLI is flat: groups title help sections, commands mount at the root.
RSpec.describe Aethor::CLI do
  let(:registered) { described_class.subcommand_classes.keys }

  let(:removed) do
    %w[
      apply
      bootstrap
      create
      current
      diff
      discover
      inspect
      list
      lock
      new
      ps
      rebind
      register
      rspec
      seed
      setup
      skills
      switch
      tls
      tools
      tree
      unregister
      validate
      version
    ]
  end

  it "does not register the groups as commands" do
    expect(registered & %w[workspace local app root]).to be_empty
  end

  it "registers group commands at the root" do
    expect(registered).to include("init", "add", "up", "status", "profile", "plan", "open_shell", "run_tests", "doctor")
  end

  it "registers no typed namespace of its own" do
    expect(described_class.subcommand_classes.values.select { |klass| klass < Aethor::Cli::Namespace }).to be_empty
  end

  it "maps public names that would shadow Ruby methods", :aggregate_failures do
    expect(described_class.map["exec"]).to eq(:exec_command)
    expect(described_class.map["test"]).to eq(:run_tests)
  end

  it "has no aliases or removed commands" do
    expect((described_class.all_commands.keys + registered) & removed).to be_empty
  end
end
