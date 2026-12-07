# frozen_string_literal: true

require "aethor/adapters/host/runtime_managers/mise"

RSpec.describe Aethor::Adapters::Host::RuntimeManagers::Mise do
  let(:runner) { Aethor::Support::ProcessRunner }

  before do
    allow(runner).to receive(:call).and_return(true)
  end

  it_behaves_like "a runtime manager adapter"

  describe ".command" do
    it "returns mise" do
      expect(described_class.command).to eq("mise")
    end
  end

  describe ".available?" do
    it "delegates to the command check" do
      checker = instance_double(Aethor::Support::CommandCheck, passes?: false)
      allow(Aethor::Support::CommandCheck).to receive(:new).with("mise").and_return(checker)
      expect(described_class.available?).to be(false)
    end
  end

  describe ".install" do
    it "installs the given tools in the directory" do
      described_class.install("ruby@3.3.0", chdir: "/work/app")
      expect(runner).to have_received(:call).with("mise", "install", "ruby@3.3.0", chdir: "/work/app")
    end
  end

  describe ".use" do
    it "pins the tool for the project" do
      described_class.use("node@22")
      expect(runner).to have_received(:call).with("mise", "use", "node@22", chdir: nil)
    end
  end

  describe ".uninstall" do
    it "removes the tool" do
      described_class.uninstall("ruby@3.2.0")
      expect(runner).to have_received(:call).with("mise", "uninstall", "ruby@3.2.0", chdir: nil)
    end
  end

  describe ".exec" do
    it "runs the command with the tools on PATH" do
      described_class.exec("bin/setup", chdir: "/work/app", tools: ["ruby@4.0.5"])
      expect(runner).to have_received(:call).with("mise", "exec", "ruby@4.0.5", "--", "bin/setup", chdir: "/work/app")
    end
  end

  describe ".trust" do
    it "trusts the config of the directory by default" do
      described_class.trust(chdir: "/work/app")
      expect(runner).to have_received(:call).with("mise", "trust", chdir: "/work/app")
    end

    it "trusts the given config file" do
      described_class.trust("/work/app/mise.toml")
      expect(runner).to have_received(:call).with("mise", "trust", "/work/app/mise.toml", chdir: nil)
    end
  end

  describe ".list" do
    let(:status) { instance_double(Process::Status, success?: true) }

    before do
      allow(Open3).to receive(:capture3).with("mise", "list").and_return(["ruby 3.3.0\n\n node 22 \n", "", status])
    end

    it "returns the installed tool lines without blanks" do
      expect(described_class.list).to eq(["ruby 3.3.0", "node 22"])
    end

    it "returns an empty list when mise fails" do
      allow(status).to receive(:success?).and_return(false)
      expect(described_class.list).to eq([])
    end
  end

  describe ".untrusted?" do
    let(:result) { ->(success, stdout) { runner::CaptureResult.new(success:, stdout:, stderr: "") } }

    it "is true when mise reports the config as untrusted" do
      allow(runner).to receive(:capture).and_return(result.call(true, "/work/app/mise.toml: untrusted\n"))
      expect(described_class.untrusted?(chdir: "/work/app")).to be(true)
    end

    it "is false when the config is trusted" do
      allow(runner).to receive(:capture).and_return(result.call(true, "/work/app/mise.toml: trusted\n"))
      expect(described_class.untrusted?(chdir: "/work/app")).to be(false)
    end

    it "is false when mise fails" do
      allow(runner).to receive(:capture).and_return(result.call(false, "x: untrusted"))
      expect(described_class.untrusted?(chdir: "/work/app")).to be(false)
    end
  end
end
