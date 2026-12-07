# frozen_string_literal: true

require "aethor/interactors/steps/workstation/start_engine"

RSpec.describe Aethor::Interactors::Steps::Workstation::StartEngine do
  let(:engine) { Aethor::Adapters::Runtime::Docker::DockerEngine }
  let(:shell) { RecordingShell.new }

  before do
    allow(engine).to receive(:ensure_engine).and_return(engine::Result.new(status: :started, probe: nil))
  end

  it "starts the engine when asked to" do
    described_class.call(shell:, start_engine: true)
    expect(engine).to have_received(:ensure_engine).with(start: true)
  end

  it "says the engine started" do
    described_class.call(shell:, start_engine: true)
    expect(shell.lines).to eq(["          ok  #{I18n.t("interactors.concerns.docker_engine_ensure.started")}"])
  end
end
