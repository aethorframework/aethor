# frozen_string_literal: true

RSpec.describe Aethor::Interactors::Steps::SelfUpdate::PackageVersions do
  let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }

  around do |example|
    reset.call { example.run }
  end

  describe ".names" do
    it "is only aethor without extensions" do
      expect(described_class.names).to eq(["aethor"])
    end

    it "lists extension packages before aethor" do
      Aethor::Extensions.register("sample") { |extension| extension.packages("sample-a", "aethor") }
      expect(described_class.names).to eq(%w[sample-a aethor])
    end
  end

  describe ".bundle_update_command" do
    it "names aethor first, then extension packages" do
      Aethor::Extensions.register("sample") { |extension| extension.packages("sample-a") }
      expect(described_class.bundle_update_command).to eq("bundle update aethor sample-a")
    end
  end

  describe "#rows" do
    let(:server) { instance_double(Aethor::Support::GemServer, latest: Gem::Version.new("0.2.0")) }
    let(:installed) { ->(_name) { Gem::Version.new("0.1.0") } }

    it "pairs installed and latest versions in update order" do
      rows = described_class.new(server:, installed:, names: %w[sample-a aethor]).rows
      expect(rows.map(&:name)).to eq(%w[sample-a aethor])
    end
  end

  describe "Row" do
    subject { row_class.new(name: "aethor", current:, latest:) }

    let(:row_class) { Aethor::Interactors::Steps::SelfUpdate::PackageVersions::Row }
    let(:current) { Gem::Version.new("0.1.0") }
    let(:latest) { Gem::Version.new("0.2.0") }

    context "when the latest version is newer" do
      it { is_expected.to be_outdated }
    end

    context "when versions match" do
      let(:current) { Gem::Version.new("0.2.0") }

      it { is_expected.not_to be_outdated }
    end

    context "when no release is known" do
      let(:latest) { nil }

      it { is_expected.not_to be_outdated }
      it { is_expected.not_to be_published }
    end

    context "when a release is known" do
      it { is_expected.to be_published }
    end

    describe "#state" do
      it "is outdated when a newer release exists" do
        expect(row_class.new(name: "aethor", current:, latest:).state).to eq(:outdated)
      end

      it "is current when the versions match" do
        expect(row_class.new(name: "aethor", current: latest, latest:).state).to eq(:current)
      end

      it "is unpublished without a release" do
        expect(row_class.new(name: "aethor", current:, latest: nil).state).to eq(:unpublished)
      end
    end

    context "when nothing is installed" do
      let(:current) { nil }

      it { is_expected.to be_outdated }
    end
  end
end
