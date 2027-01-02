# frozen_string_literal: true

require "aethor/interactors/steps/doctor/fix"

RSpec.describe Aethor::Interactors::Steps::Doctor::Fix do
  subject(:result) { described_class.call(shell:, consent:) }

  let(:shell) { RecordingShell.new }
  let(:consent) { instance_double(Aethor::Cli::Consent, interactive?: true, apply_repairs: :accepted) }
  let(:before_fix) { DoctorReports.of(DoctorFindings.missing_lock, DoctorFindings.untrusted_ca) }
  let(:after_fix) { DoctorReports.of(DoctorFindings.base.ok(:lock, "ok").with(section: :machine)) }

  def repair = Aethor::Interactors::Steps::Workstation::Fix

  before do
    allow(Aethor::Pipeline::ProductRoot).to receive(:pack?).and_return(true)
    allow(Aethor::Pipeline::Doctor::Engine).to receive(:run).and_return(before_fix, after_fix)
    allow(repair).to receive(:call!)
    allow(Aethor::Pipeline::Runtime::WorkspaceLock).to receive(:hold).and_yield
    allow(Aethor::Pipeline::Doctor::FirstSteps).to receive(:stage).and_return(:up)
  end

  it "lists what it can repair before asking" do
    result
    expect(shell.lines).to include("  - Write aethor.lock with the versions of the host tools and modules")
  end

  it "applies the repairs the user accepted" do
    result
    expect(repair).to have_received(:call!).with(having_attributes(repairs: %i[write_lock trust_ca]))
  end

  it "checks again and reports what is left" do
    result
    expect(shell.lines).to include("No problems found.")
  end

  context "when the user declines" do
    let(:consent) { instance_double(Aethor::Cli::Consent, interactive?: true, apply_repairs: :declined) }

    it "changes nothing" do
      result
      expect(repair).not_to have_received(:call!)
    end

    it "says so and still offers the fix" do
      result
      expect(shell.lines).to include("Nothing changed.", a_string_starting_with("  1. aethor doctor --fix"))
    end
  end

  context "without a terminal and without --yes" do
    let(:consent) { instance_double(Aethor::Cli::Consent, interactive?: false, apply_repairs: :unattended) }

    it "says how to apply them and which ones need a terminal" do
      result
      expect(shell.lines).to include(
        "Run aethor doctor --fix --yes to apply them.",
        "In a terminal, aethor doctor --fix also trusts the local HTTPS CA.",
      )
    end

    it "does not offer the repairs a terminal needs" do
      result
      expect(shell.lines).not_to include(a_string_including("Trust the local HTTPS CA"))
    end
  end

  context "without a terminal, when every repair needs one" do
    let(:consent) { instance_double(Aethor::Cli::Consent, interactive?: false, apply_repairs: :unattended) }
    let(:before_fix) { DoctorReports.of(DoctorFindings.untrusted_ca) }

    it "does not ask" do
      result
      expect(consent).not_to have_received(:apply_repairs)
    end

    it "says they need a terminal" do
      result
      expect(shell.lines).to include(a_string_starting_with("In a terminal"))
    end
  end

  context "when there is nothing to repair" do
    let(:before_fix) do
      DoctorReports.of(DoctorFindings.base.warning(:apps, "app lacks skills", "aethor sync").with(section: :services))
    end

    it "says so and lists the other next steps" do
      result
      expect(shell.lines).to include("Nothing for aethor to fix on this machine.", "  1. aethor sync")
    end
  end

  context "when a problem stays" do
    let(:after_fix) { DoctorReports.of(DoctorFindings.base.error(:runtime, "engine down").with(section: :containers)) }

    it "fails" do
      expect(result).to be_failure
    end
  end

  context "when another verb holds the workspace lock" do
    before do
      holder = Aethor::Pipeline::Runtime::WorkspaceLock::Holder.new(
        pid: 4242,
        command: "aethor sync",
        since: nil,
        mode: nil,
      )
      allow(Aethor::Pipeline::Runtime::WorkspaceLock)
        .to receive(:hold)
        .and_raise(Aethor::Pipeline::Runtime::WorkspaceLock::Held.new(holder))
      result
    end

    it "has asked for the repairs already" do
      expect(consent).to have_received(:apply_repairs)
    end

    it "repairs nothing" do
      expect(repair).not_to have_received(:call!)
    end
  end

  it_behaves_like "a verb that holds the workspace lock" do
    let(:act) { -> { result } }
    let(:writer) { repair }
    let(:write) { :call! }
  end
end
