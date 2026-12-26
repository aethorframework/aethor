# frozen_string_literal: true

require "aethor/config/package_manager"
require "aethor/adapters/host/package_managers/apt"

RSpec.describe Aethor::Adapters::Host::PackageManagers::Apt do
  it_behaves_like "a package manager adapter"

  describe ".command" do
    it "returns apt-get" do
      expect(described_class.command).to eq("apt-get")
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

    it "is native on a distribution like debian" do
      allow(Aethor::Support::HostOs).to receive(:release_ids).and_return(%w[custom debian])
      expect(described_class).to be_native
    end

    it "is not native on another distribution" do
      allow(Aethor::Support::HostOs).to receive(:release_ids).and_return(%w[fedora])
      expect(described_class).not_to be_native
    end

    it "is not native off Linux" do
      allow(Aethor::Support::HostOs).to receive_messages(os_key: :macos, release_ids: %w[debian])
      expect(described_class).not_to be_native
    end
  end

  describe ".available?" do
    it "delegates to the command check" do
      checker = instance_double(Aethor::Support::CommandCheck, passes?: true)
      allow(Aethor::Support::CommandCheck).to receive(:new).with("apt").and_return(checker)
      expect(described_class.available?).to be(true)
    end
  end

  describe ".install" do
    it "installs via sudo apt-get" do
      allow(Aethor::Support::ProcessRunner)
        .to receive(:call_interactive)
        .with("sudo", "apt-get", "install", "-y", "--", "mkcert")
        .and_return(true)
      expect(described_class.install("mkcert")).to be(true)
    end

    context "when installing docker-ce with a ready repo" do
      before do
        allow(Aethor::Adapters::Host::PackageManagers::DockerCeApt).to receive(:ensure_repo!).and_return(true)
        allow(Aethor::Support::ProcessRunner)
          .to receive(:call_interactive)
          .with("sudo", "apt-get", "install", "-y", "--", "docker-ce")
          .and_return(true)
      end

      it "installs docker-ce" do
        expect(described_class.install("docker-ce")).to be(true)
      end
    end

    context "when the Docker CE repo cannot be configured" do
      before do
        allow(Aethor::Adapters::Host::PackageManagers::DockerCeApt).to receive(:ensure_repo!).and_return(false)
      end

      it "returns false" do
        expect(described_class.install("docker-ce")).to be(false)
      end
    end
  end

  describe ".install_all" do
    before do
      allow(Aethor::Support::ProcessRunner)
        .to receive(:call_interactive)
        .with("sudo", "apt-get", "install", "-y", "--", "mkcert", "mise")
        .and_return(true)
    end

    it "installs multiple packages in one transaction" do
      expect(described_class.install_all(%w[mkcert mise])).to be(true)
    end

    context "when any formula is Docker CE managed" do
      before do
        allow(Aethor::Adapters::Host::PackageManagers::DockerCeApt).to receive(:ensure_repo!).and_return(true)
        allow(Aethor::Support::ProcessRunner)
          .to receive(:call_interactive)
          .with("sudo", "apt-get", "install", "-y", "--", "docker-ce", "docker-compose-plugin")
          .and_return(true)
      end

      it "ensures the CE repo once before the transaction" do
        described_class.install_all(%w[docker-ce docker-compose-plugin])
        expect(Aethor::Adapters::Host::PackageManagers::DockerCeApt).to have_received(:ensure_repo!).once
      end
    end
  end

  describe ".uninstall" do
    it "removes via sudo apt-get" do
      allow(Aethor::Support::ProcessRunner)
        .to receive(:call_interactive)
        .with("sudo", "apt-get", "remove", "-y", "--", "mkcert")
        .and_return(true)
      expect(described_class.uninstall("mkcert")).to be(true)
    end
  end

  describe ".installed?" do
    let(:success) { instance_double(Process::Status, success?: true) }
    let(:failure) { instance_double(Process::Status, success?: false) }

    it "returns true when dpkg reports installed" do
      allow(Open3).to receive(:capture3)
        .with("dpkg-query", "-W", "-f=${Status}", "mkcert")
        .and_return(["install ok installed", "", success])
      expect(described_class.installed?("mkcert")).to be(true)
    end

    it "returns false when dpkg query fails" do
      allow(Open3).to receive(:capture3)
        .with("dpkg-query", "-W", "-f=${Status}", "mkcert")
        .and_return(["", "error", failure])
      expect(described_class.installed?("mkcert")).to be(false)
    end

    it "returns false when dpkg status is not installed" do
      allow(Open3).to receive(:capture3)
        .with("dpkg-query", "-W", "-f=${Status}", "mkcert")
        .and_return(["deinstall ok config-files", "", success])
      expect(described_class.installed?("mkcert")).to be(false)
    end
  end

  describe ".list" do
    it "returns package names from dpkg-query" do
      status = instance_double(Process::Status, success?: true)
      allow(Open3).to receive(:capture3)
        .with("dpkg-query", "-W", "-f=${Package}\n")
        .and_return(["mkcert\nmise\n", "", status])
      expect(described_class.list).to eq(%w[mkcert mise])
    end

    it "returns an empty array when dpkg-query fails" do
      status = instance_double(Process::Status, success?: false)
      allow(Open3).to receive(:capture3)
        .with("dpkg-query", "-W", "-f=${Package}\n")
        .and_return(["", "error", status])
      expect(described_class.list).to eq([])
    end
  end

  describe ".update" do
    it "runs apt-get update with sudo" do
      allow(Aethor::Support::ProcessRunner)
        .to receive(:call_interactive)
        .with("sudo", "apt-get", "update")
        .and_return(true)
      expect(described_class.update).to be(true)
    end
  end

  describe ".upgrade" do
    it "upgrades a package via apt-get" do
      allow(Aethor::Support::ProcessRunner)
        .to receive(:call_interactive)
        .with("sudo", "apt-get", "install", "--only-upgrade", "-y", "--", "mkcert")
        .and_return(true)
      expect(described_class.upgrade("mkcert")).to be(true)
    end
  end

  describe ".version" do
    it "returns the dpkg version" do
      status = instance_double(Process::Status, success?: true)
      allow(Open3).to receive(:capture3)
        .with("dpkg-query", "-W", "-f=${Version}", "mkcert")
        .and_return(["1.2.3", "", status])
      expect(described_class.version("mkcert")).to eq("1.2.3")
    end

    it "returns nil when dpkg-query fails" do
      status = instance_double(Process::Status, success?: false)
      allow(Open3).to receive(:capture3)
        .with("dpkg-query", "-W", "-f=${Version}", "mkcert")
        .and_return(["", "error", status])
      expect(described_class.version("mkcert")).to be_nil
    end
  end
end
