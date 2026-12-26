# frozen_string_literal: true

require "aethor/interactors/commands/workspace/init"

RSpec.describe Aethor::Interactors::Commands::Workspace::Init do
  let(:shell) { RecordingShell.new }
  let(:result) { described_class.call(shell:) }

  let(:phases) do
    namespace = Aethor::Interactors::Steps::Init
    [namespace::Workspace, namespace::Machine, namespace::Services, namespace::Containers, namespace::Projects]
  end

  before do
    allow(Aethor::Support::Locale::Active).to receive(:ensure_for_init!)
    [*phases, Aethor::Interactors::Steps::Init::Close]
      .each { |step| allow(step).to receive(:call!) }
  end

  it "runs the phases in order, then closes" do
    expect(described_class.organized).to eq([*phases, Aethor::Interactors::Steps::Init::Close])
  end

  it "ensures the locale first" do
    result
    expect(Aethor::Support::Locale::Active).to have_received(:ensure_for_init!)
  end

  it "writes the host's file when the host has none" do
    result
    expect(Aethor::Config::HostFile.default).to exist
  end

  it "does not start the engine" do
    expect(result.start_engine).to be(false)
  end

  it "reports the phases to the shell" do
    expect(result.init_report).to be_a(Aethor::Presenters::Init)
  end

  it "runs every phase" do
    result
    expect(Aethor::Interactors::Steps::Init::Close).to have_received(:call!)
  end
end
