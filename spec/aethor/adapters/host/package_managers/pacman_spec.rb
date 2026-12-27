# frozen_string_literal: true

require "aethor/config/package_manager"
require "aethor/adapters/host/package_managers/pacman"

RSpec.describe Aethor::Adapters::Host::PackageManagers::Pacman do
  it_behaves_like "a package manager adapter"

  describe ".command" do
    it "returns pacman" do
      expect(described_class.command).to eq("pacman")
    end
  end

  describe ".os_keys" do
    it "supports Linux only" do
      expect(described_class.os_keys).to eq(%i[linux])
    end
  end

  describe ".native?" do
    before do
      allow(Aethor::Support::HostOs).to receive(:os_key).and_return(:linux)
    end

    it "is native on a distribution like arch" do
      allow(Aethor::Support::HostOs).to receive(:release_ids).and_return(%w[custom arch])
      expect(described_class).to be_native
    end

    it "is not native on another distribution" do
      allow(Aethor::Support::HostOs).to receive(:release_ids).and_return(%w[fedora])
      expect(described_class).not_to be_native
    end

    it "is not native off Linux" do
      allow(Aethor::Support::HostOs).to receive_messages(os_key: :macos, release_ids: %w[arch])
      expect(described_class).not_to be_native
    end
  end

  describe ".available?" do
    it "delegates to the command check" do
      checker = instance_double(Aethor::Support::CommandCheck, passes?: true)
      allow(Aethor::Support::CommandCheck).to receive(:new).with("pacman").and_return(checker)
      expect(described_class.available?).to be(true)
    end
  end

  describe ".install" do
    it "installs via sudo pacman" do
      allow(Aethor::Support::ProcessRunner)
        .to receive(:call_interactive)
        .with("sudo", "pacman", "-S", "--noconfirm", "--", "mkcert")
        .and_return(true)
      expect(described_class.install("mkcert")).to be(true)
    end
  end

  describe ".install_all" do
    it "installs multiple packages in one transaction with --noconfirm" do
      allow(Aethor::Support::ProcessRunner)
        .to receive(:call_interactive)
        .with("sudo", "pacman", "-S", "--noconfirm", "--", "mkcert", "mise")
        .and_return(true)
      expect(described_class.install_all(%w[mkcert mise])).to be(true)
    end

    it "returns true for an empty list" do
      expect(described_class.install_all([])).to be(true)
    end

    it "does not elevate for an empty list" do
      allow(Aethor::Support::ProcessRunner).to receive(:call_interactive)
      described_class.install_all([])
      expect(Aethor::Support::ProcessRunner).not_to have_received(:call_interactive)
    end
  end

  describe ".uninstall" do
    it "removes via sudo pacman" do
      allow(Aethor::Support::ProcessRunner)
        .to receive(:call_interactive)
        .with("sudo", "pacman", "-R", "--noconfirm", "--", "mkcert")
        .and_return(true)
      expect(described_class.uninstall("mkcert")).to be(true)
    end
  end

  describe ".installed?" do
    it "returns true when pacman -Q succeeds" do
      status = instance_double(Process::Status, success?: true)
      allow(Open3).to receive(:capture3).with("pacman", "-Q", "mkcert").and_return(["mkcert 1.0", "", status])
      expect(described_class.installed?("mkcert")).to be(true)
    end

    it "returns false when pacman -Q fails" do
      status = instance_double(Process::Status, success?: false)
      allow(Open3).to receive(:capture3).with("pacman", "-Q", "mkcert").and_return(["", "error", status])
      expect(described_class.installed?("mkcert")).to be(false)
    end
  end

  describe ".list" do
    it "returns package names from pacman -Qq" do
      status = instance_double(Process::Status, success?: true)
      allow(Open3).to receive(:capture3).with("pacman", "-Qq").and_return(["mkcert\nmise\n", "", status])
      expect(described_class.list).to eq(%w[mkcert mise])
    end

    it "returns an empty array when pacman -Qq fails" do
      status = instance_double(Process::Status, success?: false)
      allow(Open3).to receive(:capture3).with("pacman", "-Qq").and_return(["", "error", status])
      expect(described_class.list).to eq([])
    end
  end

  describe ".update" do
    it "syncs the package database" do
      allow(Aethor::Support::ProcessRunner)
        .to receive(:call_interactive)
        .with("sudo", "pacman", "-Sy")
        .and_return(true)
      expect(described_class.update).to be(true)
    end
  end

  describe ".upgrade" do
    it "reinstalls/upgrades via pacman -S" do
      allow(Aethor::Support::ProcessRunner)
        .to receive(:call_interactive)
        .with("sudo", "pacman", "-S", "--noconfirm", "--", "mkcert")
        .and_return(true)
      expect(described_class.upgrade("mkcert")).to be(true)
    end
  end

  describe ".version" do
    it "returns the pacman version field" do
      status = instance_double(Process::Status, success?: true)
      allow(Open3).to receive(:capture3)
        .with("pacman", "-Q", "mkcert")
        .and_return(["mkcert 1.2.3-1", "", status])
      expect(described_class.version("mkcert")).to eq("1.2.3-1")
    end

    it "returns nil when pacman -Q fails" do
      status = instance_double(Process::Status, success?: false)
      allow(Open3).to receive(:capture3)
        .with("pacman", "-Q", "mkcert")
        .and_return(["", "error", status])
      expect(described_class.version("mkcert")).to be_nil
    end
  end
end
