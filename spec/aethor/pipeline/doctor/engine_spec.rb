# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Doctor::Engine do
  let(:extension_check) { Class.new }
  let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }

  def local_checks = described_class::LOCAL_CHECKS

  def section = Aethor::Pipeline::Doctor::Section

  around do |example|
    reset.call { example.run }
  end

  describe ".checks" do
    it "lists the built-in checks when no extension is registered" do
      expect(described_class.checks).to eq(local_checks)
    end

    it "orders the built-in checks by section" do
      sections = local_checks.map { |check| section.of(check) }
      expect(sections).to eq(sections.sort_by { |name| section::ORDER.index(name) })
    end

    it "appends extension checks after the built-in ones" do
      Aethor::Extensions.register("sample") { |extension| extension.doctor_checks(extension_check) }
      expect(described_class.checks.last).to be(extension_check)
    end

    it "keeps the local checks first" do
      Aethor::Extensions.register("sample") { |extension| extension.doctor_checks(extension_check) }
      expect(described_class.checks.first(local_checks.size)).to eq(local_checks)
    end
  end

  describe "#run with an observer" do
    subject(:report) { described_class.run(DoctorEvents.new(events)) }

    let(:events) { [] }

    before do
      machine_check = CheckDoubles.passing(:second).tap do |check|
        check.define_singleton_method(:section) { :machine }
      end
      allow(Aethor::Pipeline::ProductRoot).to receive(:pack?).and_return(true)
      allow(described_class).to receive(:checks).and_return([CheckDoubles.passing(:first), machine_check])
    end

    it "is told about each check before and after it runs, in order" do
      report
      expect(events).to eq([[:started, :first], [:finished, :first], [:started, :second], [:finished, :second]])
    end

    it "puts each finding in the section of its check, and a check without one in the workspace" do
      expect(report.findings.map(&:section)).to eq(%i[workspace machine])
    end
  end

  describe "#run on a pack with a retired entry" do
    subject(:report) { described_class.run }

    include_context "with a seeded pack"

    before do
      make_legacy_pack
    end

    around do |example|
      Aethor::Pipeline::ProductRoot.allow_temp_root do
        Aethor::Pipeline::ProductRoot.with_explicit(root) { example.run }
      end
    end

    it "runs only the check that names it" do
      expect(report.findings.map(&:id)).to eq(%i[local_configuration])
    end
  end

  describe "#run without a pack" do
    subject(:report) { described_class.run(DoctorEvents.new(events)) }

    let(:events) { [] }

    before do
      allow(Aethor::Pipeline::ProductRoot).to receive(:pack?).and_return(false)
    end

    it "tells the observer about the missing workspace, so the report shows it" do
      report
      expect(events).to eq([[:finished, :pack]])
    end

    it "suggests creating the workspace or pointing at one" do
      expect(report.next_steps.map(&:action)).to eq(["aethor init", "aethor doctor -w PATH"])
    end
  end
end
