# frozen_string_literal: true

require "aethor/config/package_manager"
require "aethor/adapters/host/package_managers/docker_ce_apt"

RSpec.describe Aethor::Adapters::Host::PackageManagers::DockerCeApt do
  describe ".managed?" do
    it "includes docker-ce" do
      expect(described_class.managed?("docker-ce")).to be(true)
    end

    it "excludes unrelated packages" do
      expect(described_class.managed?("mkcert")).to be(false)
    end
  end

  describe ".configured?" do
    before do
      allow(File).to receive(:file?).with(described_class::LIST_PATH).and_return(list_present)
      allow(File).to receive(:file?).with(described_class::KEYRING_PATH).and_return(keyring_present)
    end

    context "when list and keyring exist" do
      let(:list_present) { true }
      let(:keyring_present) { true }

      it "returns true" do
        expect(described_class.configured?).to be(true)
      end
    end

    context "when the keyring is missing" do
      let(:list_present) { true }
      let(:keyring_present) { false }

      it "returns false" do
        expect(described_class.configured?).to be(false)
      end
    end
  end

  describe ".ensure_repo!" do
    before do
      allow(described_class).to receive_messages(
        configured?: configured,
        ubuntu_codename: "jammy",
        dpkg_arch: "amd64",
      )
    end

    context "when the repo is already configured" do
      let(:configured) { true }

      before do
        allow(Aethor::Support::ProcessRunner).to receive(:call_interactive)
        described_class.ensure_repo!
      end

      it "returns true" do
        expect(described_class.ensure_repo!).to be(true)
      end

      it "does not elevate" do
        expect(Aethor::Support::ProcessRunner).not_to have_received(:call_interactive)
      end
    end

    context "when the repo is missing" do
      let(:configured) { false }

      before do
        allow(Aethor::Support::ProcessRunner).to receive(:call_interactive).and_return(true)
      end

      it "bootstraps the repository" do
        expect(described_class.ensure_repo!).to be(true)
      end

      it "elevates through ProcessRunner" do
        described_class.ensure_repo!
        expect(Aethor::Support::ProcessRunner).to have_received(:call_interactive).at_least(:once)
      end
    end

    context "when a bootstrap step fails" do
      let(:configured) { false }

      before do
        allow(described_class).to receive(:install_prereqs).and_return(false)
      end

      it "returns false" do
        expect(described_class.ensure_repo!).to be(false)
      end
    end

    context "when ubuntu codename cannot be resolved" do
      let(:configured) { false }

      before do
        allow(described_class).to receive(:ubuntu_codename).and_return(nil)
      end

      it "returns false" do
        expect(described_class.ensure_repo!).to be(false)
      end
    end
  end

  describe ".ubuntu_codename" do
    before do
      allow(File).to receive(:file?).with(described_class::OS_RELEASE_PATH).and_return(true)
      allow(File).to receive(:readlines).with(described_class::OS_RELEASE_PATH, chomp: true).and_return(lines)
    end

    context "when UBUNTU_CODENAME is set" do
      let(:lines) { ['UBUNTU_CODENAME="jammy"', "VERSION_CODENAME=noble"] }

      it "prefers UBUNTU_CODENAME" do
        expect(described_class.ubuntu_codename).to eq("jammy")
      end
    end

    context "when only VERSION_CODENAME is set" do
      let(:lines) { ["VERSION_CODENAME=bookworm", "# comment", ""] }

      it "falls back to VERSION_CODENAME" do
        expect(described_class.ubuntu_codename).to eq("bookworm")
      end
    end

    context "when os-release has no codename" do
      let(:lines) { ["ID=linuxmint"] }

      it "returns nil" do
        expect(described_class.ubuntu_codename).to be_nil
      end
    end
  end

  describe ".dpkg_arch" do
    before do
      allow(Open3).to receive(:capture3).with("dpkg", "--print-architecture").and_return(result)
    end

    context "when dpkg succeeds" do
      let(:result) { ["arm64\n", "", instance_double(Process::Status, success?: true)] }

      it "returns the architecture" do
        expect(described_class.dpkg_arch).to eq("arm64")
      end
    end

    context "when dpkg fails" do
      let(:result) { ["", "error", instance_double(Process::Status, success?: false)] }

      it "defaults to amd64" do
        expect(described_class.dpkg_arch).to eq("amd64")
      end
    end

    context "when dpkg returns blank output" do
      let(:result) { ["\n", "", instance_double(Process::Status, success?: true)] }

      it "defaults to amd64" do
        expect(described_class.dpkg_arch).to eq("amd64")
      end
    end
  end
end
