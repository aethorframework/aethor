# frozen_string_literal: true

require "aethor/presenters/init"

RSpec.describe Aethor::Presenters::Init::Verbose do
  subject(:presenter) { described_class.new(shell, labels: ["Workspace"]) }

  let(:shell) { RecordingShell.new }
  let(:context) { Interactor::Context.new(shell:) }

  before do
    presenter.phase("Workspace", context) { context.shell.say_status(:ok, "Switched to profile default", :green) }
  end

  it "prints the title of the phase, then the steps as they go" do
    expect(shell.lines).to eq(["", "Workspace", "          ok  Switched to profile default"])
  end

  it "keeps the shell of the context" do
    expect(context.shell).to be(shell)
  end
end
