# frozen_string_literal: true

require "aethor/presenters/report/steps"
require "aethor/support/kit"

RSpec.describe Aethor::Presenters::Report::Steps do
  subject(:steps) { described_class.new(AethorKit::Report::Writer.new(shell, width: 100)) }

  let(:shell) { RecordingShell.new }

  def step = Aethor::Pipeline::Doctor::NextStep

  describe "#next_steps" do
    before do
      steps.next_steps(
        [
          step.new(action: "aethor doctor --fix", purpose: "writes aethor.lock"),
          step.new(action: "aethor sync", purpose: "links the skills of app"),
          step.new(action: "In app/aethor.yml, set metadata.name: app"),
        ],
      )
    end

    it "heads the list after a blank line" do
      expect(shell.lines.first(2)).to eq(["", "Next steps:"])
    end

    it "numbers the steps and lines up what each does" do
      expect(shell.lines[2..3]).to eq(
        ["  1. aethor doctor --fix  writes aethor.lock", "  2. aethor sync          links the skills of app"],
      )
    end

    it "writes a step without a purpose as it is" do
      expect(shell.lines.last).to eq("  3. In app/aethor.yml, set metadata.name: app")
    end
  end

  it "says nothing when there is nothing to do" do
    steps.next_steps([])
    expect(shell.lines).to be_empty
  end

  describe "#list" do
    it "writes the title, then one item per text" do
      steps.list("Can fix:", ["Write aethor.lock"])
      expect(shell.lines).to eq(["", "Can fix:", "  - Write aethor.lock"])
    end
  end
end
