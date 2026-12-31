# frozen_string_literal: true

require "aethor/adapters/runtime/docker"

RSpec.describe Aethor::Adapters::Runtime::ComposeConfigHashes do
  subject(:runtime) { Aethor::Adapters::Runtime::Docker }

  describe "#config_hashes" do
    subject(:hashes) { runtime.config_hashes("/w/render/compose.yml") }

    let(:success) { true }
    let(:stdout) { "cart abc\nwarning: something odd\n\npostgres def\n" }
    let(:capture) { Aethor::Support::ProcessRunner::CaptureResult.new(success:, stdout:, stderr: "") }

    before do
      allow(Aethor::Support::ProcessRunner).to receive(:capture).and_return(capture)
    end

    it "gives the hash of each service, leaving out what is not one" do
      expect(hashes).to eq("cart" => "abc", "postgres" => "def")
    end

    it "asks Compose for every service of the file" do
      hashes
      expect(Aethor::Support::ProcessRunner)
        .to have_received(:capture)
        .with("docker", "compose", "-f", "/w/render/compose.yml", "config", "--hash", "*")
    end

    context "when Compose fails" do
      let(:success) { false }

      it { is_expected.to be_nil }
    end
  end

  describe "#config_hash_label" do
    it "is the label Compose puts the hash in" do
      expect(runtime.config_hash_label).to eq("com.docker.compose.config-hash")
    end
  end
end
