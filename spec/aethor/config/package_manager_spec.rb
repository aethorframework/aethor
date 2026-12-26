# frozen_string_literal: true

require "aethor/config/package_manager"

%w[apt homebrew pacman].each { |stem| require "aethor/adapters/host/package_managers/#{stem}" }

RSpec.describe Aethor::Config::PackageManager do
  let(:host_file) { Aethor::Config::HostFile.default }

  def choose(name)
    host_file.write!("package_manager", name)
  end

  before do
    choose("homebrew")
  end

  shared_context "with the Homebrew adapter" do
    before do
      allow(described_class).to receive(:adapter).and_return(Aethor::Adapters::Host::PackageManagers::Homebrew)
      allow(Aethor::Support::ProcessRunner).to receive(:call).and_return(true)
    end
  end

  describe ".known_names" do
    it "lists contract adapters under adapters/package_managers" do
      expect(described_class.known_names).to contain_exactly("apt", "homebrew", "pacman")
    end

    it "excludes helper modules such as docker_ce_apt" do
      expect(described_class.known_names).not_to include("docker_ce_apt")
    end
  end

  describe ".names_for" do
    it "includes homebrew on macOS" do
      expect(described_class.names_for(os_key: :macos)).to eq(%w[homebrew])
    end

    it "includes apt, homebrew, and pacman on linux" do
      expect(described_class.names_for(os_key: :linux)).to eq(%w[apt homebrew pacman])
    end
  end

  describe ".choices" do
    it "offers the adapters that serve the OS" do
      expect(described_class.choices(os_key: :linux)).to eq(%w[apt homebrew pacman])
    end

    it "offers none on an OS no adapter serves" do
      expect(described_class.choices(os_key: :unknown)).to eq([])
    end
  end

  describe ".suggestion" do
    let(:apt) { Aethor::Adapters::Host::PackageManagers::Apt }
    let(:pacman) { Aethor::Adapters::Host::PackageManagers::Pacman }
    let(:homebrew) { Aethor::Adapters::Host::PackageManagers::Homebrew }

    before do
      allow(apt).to receive_messages(native?: false, available?: true)
      allow(pacman).to receive_messages(native?: true, available?: true)
      allow(homebrew).to receive_messages(native?: false, available?: true)
    end

    it "suggests the native one that is available" do
      expect(described_class.suggestion(os_key: :linux)).to eq("pacman")
    end

    it "suggests homebrew when the native one is not available" do
      allow(pacman).to receive(:available?).and_return(false)
      expect(described_class.suggestion(os_key: :linux)).to eq("homebrew")
    end

    it "suggests nothing on an OS no adapter serves" do
      expect(described_class.suggestion(os_key: :unknown)).to be_nil
    end
  end

  describe ".adapter" do
    it "loads the Homebrew adapter" do
      expect(described_class.adapter).to eq(Aethor::Adapters::Host::PackageManagers::Homebrew)
    end

    it "loads the Apt adapter" do
      choose("apt")
      expect(described_class.adapter).to eq(Aethor::Adapters::Host::PackageManagers::Apt)
    end

    it "loads the Pacman adapter" do
      choose("pacman")
      expect(described_class.adapter).to eq(Aethor::Adapters::Host::PackageManagers::Pacman)
    end

    context "when the adapter file is missing" do
      before do
        choose("unknown_pm")
      end

      it "raises KeyError" do
        expect { described_class.adapter }.to raise_error(KeyError, /Package manager adapter not found/)
      end
    end
  end

  describe "adapter contract" do
    shared_examples "a package manager adapter" do |stem, klass, os_keys, batch:|
      subject(:adapter) { described_class.adapter }

      before do
        choose("#{stem}")
      end

      it "resolves #{stem} to its class" do
        expect(adapter).to eq(klass)
      end

      it "declares the OS keys for #{stem}" do
        expect(adapter.os_keys).to eq(os_keys)
      end

      it "declares batch support for #{stem}" do
        expect(adapter.supports_batch_install?).to be(batch)
      end

      it "responds to the adapter interface for #{stem}" do
        expect(adapter).to respond_to(*%i[command available? install uninstall installed? list update upgrade version])
      end
    end

    it_behaves_like "a package manager adapter",
      "apt",
      Aethor::Adapters::Host::PackageManagers::Apt,
      %i[linux],
      batch: true
    it_behaves_like "a package manager adapter",
      "homebrew",
      Aethor::Adapters::Host::PackageManagers::Homebrew,
      %i[macos linux],
      batch: false
    it_behaves_like "a package manager adapter",
      "pacman",
      Aethor::Adapters::Host::PackageManagers::Pacman,
      %i[linux],
      batch: true
  end

  describe ".supports_batch_install?" do
    it "is true for pacman" do
      allow(described_class).to receive(:adapter).and_return(Aethor::Adapters::Host::PackageManagers::Pacman)
      expect(described_class.supports_batch_install?).to be(true)
    end

    it "is false for Homebrew" do
      allow(described_class).to receive(:adapter).and_return(Aethor::Adapters::Host::PackageManagers::Homebrew)
      expect(described_class.supports_batch_install?).to be(false)
    end
  end

  {
    install: %w[brew install],
    uninstall: %w[brew uninstall],
    upgrade: %w[brew upgrade],
    install_cask: %w[brew install --cask],
    uninstall_cask: %w[brew uninstall --cask],
    upgrade_cask: %w[brew upgrade --cask],
  }.each do |method_name, argv|
    describe ".#{method_name}" do
      subject(:outcome) { described_class.public_send(method_name, "mise") }

      include_context "with the Homebrew adapter"

      it "returns true through the Homebrew adapter" do
        expect(outcome).to be(true)
      end

      it "runs #{argv.join(" ")} through the Homebrew adapter" do
        outcome
        expect(Aethor::Support::ProcessRunner).to have_received(:call).with(*argv, "mise")
      end

      it "returns false when the command fails" do
        allow(Aethor::Support::ProcessRunner).to receive(:call).and_return(false)
        expect(outcome).to be(false)
      end
    end
  end

  describe ".install_all" do
    subject(:result) { described_class.install_all(formulae) }

    include_context "with the Homebrew adapter"

    let(:formulae) { %w[a b] }

    context "with an adapter without batching" do
      let(:formulae) { ["a", "", :b] }
      let(:calls) { [] }

      before do
        allow(Aethor::Support::ProcessRunner).to receive(:call) do |*args|
          calls << args
          true
        end
      end

      it "succeeds" do
        expect(result).to be(true)
      end

      it "installs sequentially" do
        result
        expect(calls).to eq([%w[brew install a], %w[brew install b]])
      end
    end

    context "when a formula fails" do
      before do
        allow(Aethor::Support::ProcessRunner).to receive(:call).with("brew", "install", "a").and_return(false)
      end

      it "returns false" do
        expect(result).to be(false)
      end

      it "stops at the first failing formula" do
        result
        expect(Aethor::Support::ProcessRunner).not_to have_received(:call).with("brew", "install", "b")
      end
    end

    context "with an empty list" do
      let(:formulae) { [nil, ""] }

      it "succeeds" do
        expect(result).to be(true)
      end

      it "runs nothing" do
        result
        expect(Aethor::Support::ProcessRunner).not_to have_received(:call)
      end
    end

    context "when the adapter supports batching" do
      let(:pacman) do
        class_double(
          Aethor::Adapters::Host::PackageManagers::Pacman,
          supports_batch_install?: true,
          install_all: true,
        )
      end

      before do
        allow(described_class).to receive(:adapter).and_return(pacman)
      end

      it "delegates to the adapter" do
        result
        expect(pacman).to have_received(:install_all).with(%w[a b])
      end
    end
  end
end
