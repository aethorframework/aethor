# frozen_string_literal: true

require "aethor/adapters/runtime/docker"

RSpec.describe Aethor::Adapters::Runtime::Docker::ContextSocket do
  let(:runner) { Aethor::Support::ProcessRunner }

  def capture(success:, stdout: "")
    runner::CaptureResult.new(success:, stdout:, stderr: "")
  end

  describe ".resolve" do
    it "reads the host of the active context" do
      json = '{"Endpoints":{"docker":{"Host":"unix:///Users/me/.docker/run/docker.sock"}}}'
      allow(runner).to receive(:capture).and_return(capture(success: true, stdout: json))
      expect(described_class.resolve).to eq("/Users/me/.docker/run/docker.sock")
    end

    it "is nil when there is no context to ask" do
      allow(runner).to receive(:capture).and_return(capture(success: false))
      expect(described_class.resolve).to be_nil
    end
  end
end
