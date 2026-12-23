# frozen_string_literal: true

require "aethor/interactors/steps/workstation/fix"

RSpec.describe Aethor::Interactors::Steps::Workstation::Fix do
  let(:repairs) { %i[install_tools start_engine write_lock trust_ca] }
  let(:consent) { instance_double(Aethor::Cli::Consent, package_manager_ready?: true) }
  let(:ran) { [] }
  let(:result) { described_class.call(consent:, repairs:) }

  def steps = Aethor::Interactors::Steps

  before do
    [
      steps::Workstation::InstallTools,
      steps::Workstation::StartEngine,
      steps::Workspace::Lock,
      steps::Workstation::TrustCa,
      steps::Workstation::RemoveLeftovers,
    ].each { |step| allow(step).to receive(:call!) { ran << step } }
  end

  it "installs the tools, which also starts the engine, writes the lock, then trusts the CA" do
    result
    expect(ran).to eq([steps::Workstation::InstallTools, steps::Workspace::Lock, steps::Workstation::TrustCa])
  end

  it "asks the tool install to start the engine" do
    result
    expect(steps::Workstation::InstallTools).to have_received(:call!).with(having_attributes(start_engine: true))
  end

  context "when only the engine and the lock need it" do
    let(:repairs) { %i[start_engine write_lock] }

    it "starts the engine without installing tools" do
      result
      expect(ran).to eq([steps::Workstation::StartEngine, steps::Workspace::Lock])
    end
  end

  context "when a former workspace name left images or databases" do
    let(:repairs) { %i[write_lock remove_leftovers] }

    it "writes the lock, then deletes them" do
      result
      expect(ran).to eq([steps::Workspace::Lock, steps::Workstation::RemoveLeftovers])
    end
  end

  context "when tools were installed but the lock was not asked for" do
    let(:repairs) { %i[install_tools] }

    it "still writes the lock, which records their versions" do
      result
      expect(ran).to eq([steps::Workstation::InstallTools, steps::Workspace::Lock])
    end
  end

  context "when the user cancels the package manager choice" do
    let(:consent) { instance_double(Aethor::Cli::Consent, package_manager_ready?: false) }

    it "halts before repairing anything" do
      expect(result).to have_attributes(halted: true)
    end

    it "installs nothing" do
      result
      expect(ran).to be_empty
    end
  end
end
