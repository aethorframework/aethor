# frozen_string_literal: true

require "aethor/presenters/doctor"

RSpec.describe Aethor::Presenters::Doctor::Sections do
  subject(:sections) { described_class.new(AethorKit::Report::Writer.new(shell, width: 100)) }

  let(:shell) { RecordingShell.new }
  let(:base) { Aethor::Pipeline::Doctor::Checks::Base }

  it "says what an all-clear section covers, from the notes of its checks" do
    sections.call(
      DoctorReports.of(base.ok(:profile, "ok", note: "profile default"), base.ok(:resolution, "ok", note: "6 modules"))
    )
    expect(shell.lines).to eq(["          ok  Workspace  profile default, 6 modules"])
  end

  it "falls back to what the section covers when its checks add no note" do
    sections.call(DoctorReports.of(base.ok(:lock, "ok").with(section: :machine)))
    expect(shell.lines).to eq(["          ok  This machine  host tools, HTTPS CA and aethor.lock"])
  end

  it "lines the summaries up after the longest label" do
    sections.call(DoctorReports.of(base.ok(:a, "ok", note: "x"), base.ok(:b, "ok", note: "y").with(section: :machine)))
    expect(shell.lines).to eq(["          ok  Workspace     x", "          ok  This machine  y"])
  end

  context "when a section has problems" do
    before do
      broken = base.error(:lock, "lock broken", details: ["lock broken", "at line 3"]).with(section: :machine)
      sections.call(DoctorReports.of(DoctorFindings.untrusted_ca, broken))
    end

    it "labels the section with its worst status" do
      expect(shell.lines.first).to eq("       error  This machine")
    end

    it "lists each problem under it, with the details a check gives" do
      expect(shell.lines.drop(1))
        .to eq(["#{' ' * 14}- CA not trusted", "#{' ' * 14}- lock broken", "#{' ' * 14}- at line 3"])
    end
  end
end
