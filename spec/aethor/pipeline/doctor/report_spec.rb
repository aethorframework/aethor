# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Doctor::Report do
  subject(:report) { described_class.new(findings:) }

  let(:base) { Aethor::Pipeline::Doctor::Checks::Base }
  let(:step) { Aethor::Pipeline::Doctor::NextStep }

  let(:findings) do
    [
      base.ok(:workspace, "fine").with(section: :workspace),
      base.warning(:lock, "no lock", repairs: [:write_lock]).with(section: :machine),
      base
        .warning(:apps, "app lacks skills", step.new(action: "aethor sync", purpose: "links app"))
        .with(section: :services),
      base.error(:runtime, "engine down", repairs: [:start_engine]).with(section: :containers),
    ]
  end

  describe "#sections" do
    it "groups the findings by section, in the order of the report" do
      expect(report.sections.map(&:name)).to eq(%i[workspace machine containers services])
    end
  end

  describe "#repairs" do
    it "lists each repair once, in the order the fix applies them" do
      expect(report.repairs).to eq(%i[start_engine write_lock])
    end
  end

  describe "#next_steps" do
    it "starts with what the errors need, and offers the repairs as one aethor doctor --fix" do
      expect(report.next_steps.map(&:action)).to eq(["aethor doctor --fix", "aethor sync"])
    end

    it "says what aethor doctor --fix does" do
      expect(report.next_steps.first.purpose).to eq("starts the container engine and writes aethor.lock")
    end

    it "leaves the repairs out of the manual steps" do
      expect(report.manual_steps.map(&:action)).to eq(["aethor sync"])
    end

    context "when two findings ask for the same action" do
      let(:findings) do
        [
          base.warning(:a, "x", step.new(action: "aethorify init, in app", purpose: "adds api_docs")),
          base.warning(:b, "y", step.new(action: "aethorify init, in app", purpose: "brings spec.api up to date")),
        ]
      end

      it "lists it once, with each thing it does" do
        expect(report.next_steps).to eq(
          [step.new(action: "aethorify init, in app", purpose: "adds api_docs, brings spec.api up to date")],
        )
      end
    end
  end
end
