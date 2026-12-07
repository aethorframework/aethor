# frozen_string_literal: true

require "aethor/presenters/doctor"

RSpec.describe Aethor::Presenters::Doctor::Verbose do
  subject(:presenter) do
    described_class.new(shell, writer: AethorKit::Report::Writer.new(shell, width: 100))
  end

  let(:shell) { RecordingShell.new }

  it "prints each check as it ends, with its id and what to do" do
    presenter.finished(DoctorFindings.missing_lock)
    expect(shell.lines)
      .to eq(["     warning  lock: aethor.lock does not exist yet", "#{' ' * 14}-> aethor doctor --fix"])
  end

  it "prints the problems of a check under its line" do
    presenter.finished(DoctorFindings.base.warning(:apps, "1 app", "aethor sync", details: ["app: missing skills"]))
    expect(shell.lines.drop(1)).to eq(["#{' ' * 14}- app: missing skills", "#{' ' * 14}-> aethor sync"])
  end

  it "does not print the sections again" do
    presenter.sections(DoctorReports.of(DoctorFindings.missing_lock))
    expect(shell.lines).to be_empty
  end
end
