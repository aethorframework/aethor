# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Presenters::Doctor do
  subject(:presenter) do
    described_class.new(shell, writer: AethorKit::Report::Writer.new(shell, width: 100), progress:)
  end

  let(:shell) { RecordingShell.new }
  let(:out) { TerminalOutput.new(tty: true) }
  let(:progress) { described_class::Progress.new(out:) }

  describe "progress" do
    def shown = out.string.gsub(/\e\[[0-9;?]*[a-zA-Z]/, "")

    before do
      AethorKit::Style.use_palette(AethorKit::Style::Palette.new(theme: :dark, truecolor: true))
    end

    after do
      progress.clear
      AethorKit::Style.use_palette(nil)
    end

    it "shows the running check after the bolt, in the status column" do
      presenter.started(:images)
      sleep 0.05
      expect(shown).to include("#{" " * 11}ϟ  checking images...")
    end

    it "draws the bolt in the amber of the brand on a terminal" do
      presenter.started(:images)
      sleep 0.05
      expect(out.string).to include("\e[38;2;204;119;5mϟ\e[0m")
    end

    it "keeps the bolt spinning from one check to the next" do
      presenter.started(:images)
      presenter.finished(DoctorFindings.images)
      presenter.started(:lock)
      sleep 0.2
      expect(shown).to include("ϟ  checking lock...")
    end

    it "clears it before the report" do
      presenter.started(:images)
      presenter.sections(DoctorReports.of(DoctorFindings.images))
      expect(out.string).to end_with(described_class::Progress::CLEAR)
    end

    context "when stdout is not a terminal" do
      let(:out) { TerminalOutput.new(tty: false) }

      it "writes no progress line" do
        presenter.started(:images)
        expect(out.string).to eq("")
      end
    end
  end

  describe "the short report" do
    it "prints nothing while the checks run" do
      presenter.finished(DoctorFindings.missing_lock)
      expect(shell.lines).to be_empty
    end

    it "prints the sections once the checks ended" do
      presenter.sections(DoctorReports.of(DoctorFindings.images, DoctorFindings.missing_lock))
      expect(shell.lines.first).to eq("          ok  Workspace     4 images available")
    end
  end

  describe "#summary" do
    context "without problems" do
      let(:clean) { ["", "No problems found.", "", "Next steps:"] }
      let(:first_steps) { ["  1. aethor up    starts the containers", "  2. aethor help  lists every command"] }

      before do
        allow(Aethor::Pipeline::Doctor::FirstSteps).to receive(:stage).and_return(:up)
      end

      it "says so, and how to get the workspace going" do
        presenter.summary(DoctorReports.of(DoctorFindings.images))
        expect(shell.lines).to eq(clean + first_steps)
      end
    end

    it "counts the problems and lists the next steps" do
      presenter.summary(DoctorReports.of(DoctorFindings.missing_lock))
      expect(shell.lines).to eq(["", "1 warning.", "", "Next steps:", "  1. aethor doctor --fix  writes aethor.lock"])
    end

    it "lists the steps it is given" do
      presenter.summary(DoctorReports.of(DoctorFindings.missing_lock), [])
      expect(shell.lines).to eq(["", "1 warning."])
    end
  end

  describe "#fix_note" do
    it "says what the fix does with its interpolations" do
      presenter.fix_note(:needs_terminal, purposes: "trusts the local HTTPS CA")
      expect(shell.lines).to eq(["", "In a terminal, aethor doctor --fix also trusts the local HTTPS CA."])
    end
  end

  describe "#framed" do
    it "writes a blank line before and after the block" do
      presenter.framed { shell.say("applied") }
      expect(shell.lines).to eq(["", "applied", ""])
    end
  end
end
