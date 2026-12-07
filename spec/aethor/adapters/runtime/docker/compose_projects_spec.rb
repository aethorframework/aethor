# frozen_string_literal: true

require "aethor/adapters/runtime/docker"

RSpec.describe Aethor::Adapters::Runtime::Docker::ComposeProjects do
  let(:runner) { Aethor::Support::ProcessRunner }
  let(:compose_file) { "/work/render/platform.compose.yml" }
  let(:answer) { runner::CaptureResult.new(success: true, stdout: "cart\nshop\ncart\n\n", stderr: "") }

  let(:query) do
    [
      "docker", "ps", "--all",
      "--filter", "label=com.docker.compose.project.config_files=#{compose_file}",
      "--format", '{{.Label "com.docker.compose.project"}}'
    ]
  end

  before do
    allow(runner).to receive(:capture).and_return(answer)
  end

  it "lists each project the Compose file started once" do
    expect(described_class.of(compose_file)).to eq(%w[cart shop])
  end

  it "asks for the containers started from that file, stopped ones included" do
    described_class.of(compose_file)
    expect(runner).to have_received(:capture).with(*query)
  end

  context "when the engine does not answer" do
    let(:answer) { runner::CaptureResult.new(success: false, stdout: "", stderr: "Cannot connect") }

    it "lists none" do
      expect(described_class.of(compose_file)).to eq([])
    end
  end
end
