# frozen_string_literal: true

require "aethor/interactors/steps/init/phase"
require "aethor/presenters/init"

RSpec.describe Aethor::Interactors::Steps::Init::Phase do
  let(:shell) { RecordingShell.new }
  let(:result) { phase.call(shell:, init_report: report) }

  let(:step) do
    Class.new(Aethor::Interactors::Base) do
      def call
        say_status(:ok, "did the step", :green)
        context.done = true
      end
    end
  end

  let(:phase) do
    inner = step
    Class.new(described_class) do
      const_set(:SCOPE, "interactors.steps.init.workspace")
      flow inner

      private

      def summary = "all done"
    end
  end

  let(:report) do
    Aethor::Presenters::Init.new(
      shell,
      labels: ["Workspace"],
      writer: AethorKit::Report::Writer.new(shell, width: 100),
    )
  end

  before do
    stub_const("PhaseSpecStep", step)
  end

  it "names the phase with the label of its scope" do
    expect(phase.label).to eq("Workspace")
  end

  it "runs its steps" do
    expect(result.done).to be(true)
  end

  it "reports the phase as one line with its summary" do
    result
    expect(shell.lines).to eq(["          ok  Workspace  all done"])
  end

  it "asks a subclass for the summary" do
    bare = Class.new(described_class) { const_set(:SCOPE, "interactors.steps.init.workspace") }
    expect { bare.call(shell:, init_report: report) }.to raise_error(NotImplementedError)
  end

  it_behaves_like "a verb that holds the workspace lock" do
    let(:act) { -> { result } }
    let(:writer) { step }
    let(:write) { :call! }

    before do
      allow(step).to receive(:call!)
    end
  end
end
