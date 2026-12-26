# frozen_string_literal: true

require "aethor/config/package_manager"
require "aethor/adapters/host/package_managers/homebrew"

RSpec.describe Aethor::Adapters::Host::PackageManagers::Homebrew do
  it_behaves_like "a package manager adapter"

  describe ".command" do
    it "returns brew" do
      expect(described_class.command).to eq("brew")
    end
  end

  describe ".os_keys" do
    it "supports macOS and Linux" do
      expect(described_class.os_keys).to eq(%i[macos linux])
    end
  end

  describe ".native?" do
    it "is native on macOS" do
      allow(Aethor::Support::HostOs).to receive(:os_key).and_return(:macos)
      expect(described_class).to be_native
    end

    it "is not native on Linux" do
      allow(Aethor::Support::HostOs).to receive(:os_key).and_return(:linux)
      expect(described_class).not_to be_native
    end
  end

  describe ".available?" do
    it "delegates to the command check" do
      checker = instance_double(Aethor::Support::CommandCheck, passes?: true)
      allow(Aethor::Support::CommandCheck).to receive(:new).with("homebrew").and_return(checker)
      expect(described_class.available?).to be(true)
    end
  end

  describe ".install" do
    context "when brew install succeeds" do
      it "returns true" do
        allow(Aethor::Support::ProcessRunner)
          .to receive(:call)
          .with("brew", "install", "mise")
          .and_return(true)
        expect(described_class.install("mise")).to be(true)
      end
    end

    context "when brew install fails" do
      it "returns false" do
        allow(Aethor::Support::ProcessRunner)
          .to receive(:call)
          .with("brew", "install", "mise")
          .and_return(false)
        expect(described_class.install("mise")).to be(false)
      end
    end

    context "when installing a cask" do
      it "passes --cask to brew" do
        allow(Aethor::Support::ProcessRunner)
          .to receive(:call)
          .with("brew", "install", "--cask", "docker")
          .and_return(true)
        expect(described_class.install_cask("docker")).to be(true)
      end
    end
  end

  describe ".uninstall" do
    context "when brew uninstall succeeds" do
      it "returns true" do
        allow(Aethor::Support::ProcessRunner).to receive(:call).with("brew", "uninstall", "mise").and_return(true)
        expect(described_class.uninstall("mise")).to be(true)
      end
    end

    context "when uninstalling a cask" do
      it "passes --cask to brew" do
        allow(Aethor::Support::ProcessRunner)
          .to receive(:call)
          .with("brew", "uninstall", "--cask", "docker")
          .and_return(true)
        expect(described_class.uninstall_cask("docker")).to be(true)
      end
    end
  end

  describe ".installed?" do
    let(:success) { instance_double(Process::Status, success?: true) }
    let(:failure) { instance_double(Process::Status, success?: false) }

    it "returns true when the formula is listed" do
      allow(Open3).to receive(:capture3).with("brew", "list", "--formula", "mise").and_return(["", "", success])
      expect(described_class.installed?("mise")).to be(true)
    end

    it "returns true when the cask is listed" do
      allow(Open3).to receive(:capture3).with("brew", "list", "--formula", "docker").and_return(["", "", failure])
      allow(Open3).to receive(:capture3).with("brew", "list", "--cask", "docker").and_return(["", "", success])
      expect(described_class.installed?("docker")).to be(true)
    end

    it "returns false when neither formula nor cask is listed" do
      allow(Open3).to receive(:capture3).with("brew", "list", "--formula", "docker").and_return(["", "", failure])
      allow(Open3).to receive(:capture3).with("brew", "list", "--cask", "docker").and_return(["", "", failure])
      expect(described_class.installed?("docker")).to be(false)
    end
  end

  describe ".list" do
    context "when brew list succeeds" do
      it "returns installed formula names" do
        status = instance_double(Process::Status, success?: true)
        allow(Open3).to receive(:capture3).with("brew", "list").and_return(["mise\npodman\n", "", status])
        expect(described_class.list).to eq(["mise", "podman"])
      end
    end

    context "when brew list fails" do
      it "returns an empty array" do
        status = instance_double(Process::Status, success?: false)
        allow(Open3).to receive(:capture3).with("brew", "list").and_return(["", "error", status])
        expect(described_class.list).to eq([])
      end
    end
  end

  describe ".update" do
    context "when brew update succeeds" do
      it "returns true" do
        allow(Aethor::Support::ProcessRunner).to receive(:call).with("brew", "update").and_return(true)
        expect(described_class.update).to be(true)
      end
    end
  end

  describe ".upgrade" do
    context "when brew upgrade succeeds" do
      it "returns true" do
        allow(Aethor::Support::ProcessRunner).to receive(:call).with("brew", "upgrade", "mise").and_return(true)
        expect(described_class.upgrade("mise")).to be(true)
      end
    end

    context "when upgrading a cask" do
      it "passes --cask to brew" do
        allow(Aethor::Support::ProcessRunner)
          .to receive(:call)
          .with("brew", "upgrade", "--cask", "docker")
          .and_return(true)
        expect(described_class.upgrade_cask("docker")).to be(true)
      end
    end
  end

  describe ".version" do
    it "returns nil when brew list --versions fails" do
      status = instance_double(Process::Status, success?: false)
      allow(Open3).to receive(:capture3)
        .with("brew", "list", "--versions", "missing")
        .and_return(["", "error", status])
      expect(described_class.version("missing")).to be_nil
    end
  end
end
