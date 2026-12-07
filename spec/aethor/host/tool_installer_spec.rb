# frozen_string_literal: true

require "aethor/host/tool_installer"

RSpec.describe Aethor::Host::ToolInstaller do
  let(:tool_hash) { { name: "mise", options: nil, version: nil } }
  let(:present) { false }
  let(:installed) { false }
  let(:tool) { tool_hash }

  def package_manager = Aethor::Config::PackageManager

  def cask_hash = { name: "docker", options: { formula: "docker-desktop", cask: true }, version: nil }

  before do
    allow(package_manager).to receive_messages(
      available?: true,
      installed?: installed,
      install: true,
      uninstall: true,
      upgrade: true,
      install_cask: true,
      uninstall_cask: true,
      upgrade_cask: true,
      supports_batch_install?: false,
    )
    allow(Aethor::Support::CommandCheck)
      .to receive(:new)
      .and_return(instance_double(Aethor::Support::CommandCheck, passes?: present))
  end

  describe ".install" do
    subject(:result) { described_class.install(tool) }

    context "with a missing tool" do
      before do
        result
      end

      it { is_expected.to eq(:installed) }

      it "installs it via the package manager" do
        expect(package_manager).to have_received(:install).with("mise")
      end
    end

    context "with a cask tool" do
      let(:tool) { cask_hash }

      before do
        result
      end

      it { is_expected.to eq(:installed) }

      it "installs it through install_cask" do
        expect(package_manager).to have_received(:install_cask).with("docker-desktop")
      end
    end

    context "when the install fails" do
      before do
        allow(package_manager).to receive(:install).and_return(false)
      end

      it { is_expected.to eq(:not_installable) }
    end

    context "when the formula is missing for this package manager" do
      let(:tool) { { name: "x", options: { formula: { "apt" => "x" } }, version: nil } }

      before do
        allow(package_manager).to receive(:name).and_return("homebrew")
      end

      it { is_expected.to eq(:not_installable) }
    end

    context "without a package manager" do
      before do
        allow(package_manager).to receive(:available?).and_return(false)
      end

      it { is_expected.to eq(:unavailable) }
    end

    context "when the tool is already present" do
      let(:present) { true }

      before do
        result
      end

      it { is_expected.to eq(:exists) }

      it "does not install" do
        expect(package_manager).not_to have_received(:install)
      end
    end
  end

  describe ".uninstall" do
    subject(:result) { described_class.uninstall(tool) }

    let(:present) { true }
    let(:installed) { true }

    context "with a regular tool" do
      before do
        result
      end

      it { is_expected.to eq(:uninstalled) }

      it "uninstalls it" do
        expect(package_manager).to have_received(:uninstall).with("mise")
      end
    end

    context "with a cask" do
      let(:tool) { cask_hash }

      before do
        result
      end

      it { is_expected.to eq(:uninstalled) }

      it "uses uninstall_cask" do
        expect(package_manager).to have_received(:uninstall_cask).with("docker-desktop")
      end
    end

    context "when the uninstall fails" do
      before do
        allow(package_manager).to receive(:uninstall).and_return(false)
      end

      it { is_expected.to eq(:failed) }
    end

    context "when the tool is present but not managed" do
      let(:installed) { false }

      before do
        result
      end

      it { is_expected.to eq(:absent) }

      it "does not uninstall" do
        expect(package_manager).not_to have_received(:uninstall)
      end
    end

    context "when the tool is not present" do
      let(:present) { false }

      it { is_expected.to eq(:absent) }
    end
  end

  describe ".reinstall" do
    subject(:result) { described_class.reinstall(tool) }

    let(:present) { true }
    let(:installed) { true }
    let(:calls) { [] }

    before do
      allow(package_manager).to receive(:uninstall) { calls << :uninstall }
      allow(package_manager).to receive(:install) { calls << :install }
    end

    context "when present and managed" do
      before do
        result
      end

      it { is_expected.to eq(:reinstalled) }

      it "uninstalls then installs" do
        expect(calls).to eq(%i[uninstall install])
      end

      it "uninstalls the tool by name" do
        expect(package_manager).to have_received(:uninstall).with("mise")
      end

      it "installs the tool by name" do
        expect(package_manager).to have_received(:install).with("mise")
      end
    end

    context "when the uninstall fails" do
      before do
        allow(package_manager).to receive(:uninstall).and_return(false)
        result
      end

      it { is_expected.to eq(:failed) }

      it "skips install" do
        expect(package_manager).not_to have_received(:install)
      end
    end

    context "when not present" do
      let(:present) { false }

      before do
        result
      end

      it { is_expected.to eq(:reinstalled) }

      it "installs without uninstalling" do
        expect(package_manager).not_to have_received(:uninstall)
      end
    end
  end

  describe ".upgrade" do
    subject(:result) { described_class.upgrade(tool) }

    let(:present) { true }

    context "with a regular tool" do
      before do
        result
      end

      it { is_expected.to eq(:upgraded) }

      it "upgrades it" do
        expect(package_manager).to have_received(:upgrade).with("mise")
      end
    end

    context "with a cask" do
      let(:tool) { cask_hash }

      before do
        result
      end

      it "uses upgrade_cask" do
        expect(package_manager).to have_received(:upgrade_cask).with("docker-desktop")
      end
    end

    context "when the upgrade fails" do
      before do
        allow(package_manager).to receive(:upgrade).and_return(false)
      end

      it { is_expected.to eq(:not_installable) }
    end

    context "when the tool is not present" do
      let(:present) { false }

      it { is_expected.to eq(:failed) }
    end
  end

  describe ".package_manager_name" do
    it "returns the configured name" do
      allow(package_manager).to receive(:name).and_return("pacman")
      expect(described_class.package_manager_name).to eq("pacman")
    end
  end
end
