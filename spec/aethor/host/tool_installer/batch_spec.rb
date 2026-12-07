# frozen_string_literal: true

require "aethor/host/tool_installer"

RSpec.describe Aethor::Host::ToolInstaller::Batch do
  let(:alpha) { tool_class.new(name: "alpha", options: nil, version: nil) }
  let(:beta) { tool_class.new(name: "beta", options: nil, version: nil) }
  let(:cask) { tool_class.new(name: "gamma", options: { formula: "gamma-app", cask: true }, version: nil) }
  let(:batch_supported) { true }
  let(:present_names) { [] }

  def package_manager = Aethor::Config::PackageManager

  def tool_class = Aethor::Config::Entries::Tool

  before do
    allow(package_manager).to receive_messages(
      available?: true,
      supports_batch_install?: batch_supported,
      install_all: true,
      installed?: true,
    )
    allow(Aethor::Host::ToolCatalog).to receive(:present?) { |tool| present_names.include?(tool.name) }
    allow(Aethor::Host::ToolInstaller).to receive(:install).and_return(:installed)
  end

  describe ".batchable?" do
    it "is true for a plain formula" do
      expect(described_class.batchable?(alpha)).to be(true)
    end

    it "is false for casks" do
      expect(described_class.batchable?(cask)).to be(false)
    end

    it "is false when the formula is not a string" do
      unresolved = tool_class.new(name: "x", options: { formula: { "apt" => "x" } }, version: nil)
      allow(package_manager).to receive(:name).and_return("homebrew")
      expect(described_class.batchable?(unresolved)).to be(false)
    end
  end

  describe ".can_batch_install?" do
    it "is true when the manager batches and a formula is batchable" do
      expect(described_class.can_batch_install?([cask, alpha])).to be(true)
    end

    it "is false when only casks are given" do
      expect(described_class.can_batch_install?([cask])).to be(false)
    end

    it "accepts raw hashes" do
      expect(described_class.can_batch_install?([{ name: "alpha", options: nil, version: nil }])).to be(true)
    end

    context "when the manager does not batch" do
      let(:batch_supported) { false }

      it "is false" do
        expect(described_class.can_batch_install?([alpha])).to be(false)
      end
    end
  end

  describe ".install_missing" do
    let(:present_names) { ["beta"] }

    context "with present, pending and cask tools" do
      subject(:result) { described_class.install_missing([alpha, beta, cask]) }

      before do
        result
      end

      it { is_expected.to eq(beta => :exists, alpha => :installed, cask => :installed) }

      it "keeps the status key order" do
        expect(result.keys).to eq([beta, alpha, cask])
      end

      it "installs pending formulas in one transaction" do
        expect(package_manager).to have_received(:install_all).with(["alpha"])
      end

      it "installs casks one by one" do
        expect(Aethor::Host::ToolInstaller).to have_received(:install).with(cask)
      end
    end

    it "marks a batch member :not_installable when it is still missing afterwards" do
      allow(package_manager).to receive(:installed?).and_return(false)
      expect(described_class.install_missing([alpha])).to eq(alpha => :not_installable)
    end

    it "does not call install_all when everything exists" do
      described_class.install_missing([beta])
      expect(package_manager).not_to have_received(:install_all)
    end

    context "when the manager does not batch" do
      subject(:result) { described_class.install_missing([alpha, beta]) }

      let(:batch_supported) { false }

      before do
        result
      end

      it { is_expected.to eq(alpha => :installed, beta => :installed) }

      it "does not call install_all" do
        expect(package_manager).not_to have_received(:install_all)
      end
    end

    context "when the package manager is missing" do
      before do
        allow(package_manager).to receive(:available?).and_return(false)
      end

      it "reports :unavailable" do
        expect(described_class.install_missing([alpha])).to eq(:unavailable)
      end
    end
  end
end
