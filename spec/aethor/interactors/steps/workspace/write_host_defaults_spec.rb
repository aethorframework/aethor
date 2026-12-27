# frozen_string_literal: true

require "aethor/interactors/steps/workspace/write_host_defaults"

RSpec.describe Aethor::Interactors::Steps::Workspace::WriteHostDefaults do
  let(:shell) { RecordingShell.new }
  let(:host_file) { Aethor::Config::HostFile.default }

  context "without a host.yml", :without_host_file do
    before do
      described_class.call(shell:)
    end

    it "writes the packaged choices" do
      expect(host_file.read.keys).to include("runtime", "runtime_manager", "ingress", "dns", "tls")
    end

    it "says what it wrote" do
      expect(shell.lines).to include(a_string_including("host.yml (runtime, runtime_manager, ingress, dns, tls)"))
    end
  end

  context "with a host.yml that makes a choice", :without_host_file do
    before do
      host_file.write!("runtime", "podman")
      described_class.call(shell:)
    end

    it "keeps it" do
      expect(host_file.value("runtime")).to eq("podman")
    end
  end

  context "with a host.yml that makes every choice" do
    before do
      described_class.call(shell:)
    end

    it "says nothing" do
      expect(shell.lines).to be_empty
    end
  end
end
