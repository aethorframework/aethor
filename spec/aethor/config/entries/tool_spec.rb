# frozen_string_literal: true

require "aethor/config/entries/tool"

RSpec.describe Aethor::Config::Entries::Tool do
  describe "#present?" do
    let(:runner) { Aethor::Support::ProcessRunner }

    it "runs the probe a tool declares" do
      ok = Aethor::Support::ProcessRunner::CaptureResult.new(success: true, stdout: "", stderr: "")
      allow(runner).to receive(:capture).with("runtime", "compose", "version").and_return(ok)
      expect(described_class.new(name: "plugin", options: { probe: %w[runtime compose version] })).to be_present
    end

    it "looks the command up on PATH without a probe" do
      check = instance_double(Aethor::Support::CommandCheck, passes?: false)
      allow(Aethor::Support::CommandCheck).to receive(:new).with("jq").and_return(check)
      expect(described_class.new(name: "jq")).not_to be_present
    end
  end
end
