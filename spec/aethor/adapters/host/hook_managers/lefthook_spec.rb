# frozen_string_literal: true

require "aethor/adapters/host/hook_managers/lefthook"

RSpec.describe Aethor::Adapters::Host::HookManagers::Lefthook do
  let(:runner) { Aethor::Support::ProcessRunner }

  it_behaves_like "a hook manager adapter"

  describe ".command" do
    it "returns lefthook" do
      expect(described_class.command).to eq("lefthook")
    end
  end

  describe ".available?" do
    it "delegates to the command check" do
      checker = instance_double(Aethor::Support::CommandCheck, passes?: true)
      allow(Aethor::Support::CommandCheck).to receive(:new).with("lefthook").and_return(checker)
      expect(described_class.available?).to be(true)
    end
  end

  describe ".install" do
    before do
      allow(runner).to receive(:call).and_return(true)
    end

    it "forces the hooks to be installed in the given directory" do
      described_class.install(chdir: "/work/app")
      expect(runner).to have_received(:call).with("lefthook", "install", "-f", chdir: "/work/app")
    end

    it "installs in the current directory by default" do
      described_class.install
      expect(runner).to have_received(:call).with("lefthook", "install", "-f", chdir: nil)
    end

    it "returns false when lefthook fails" do
      allow(runner).to receive(:call).and_return(false)
      expect(described_class.install).to be(false)
    end
  end
end
