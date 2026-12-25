# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Registry do
  subject(:registry) { described_class.new }

  let(:fake_ingress) do
    Class.new(Aethor::Adapters::Capabilities::Service) do
      class << self
        def module_name = "fake"
        def ingress_id = "fake"
        def route_labels(**) = {}
        def dashboard_labels(**) = {}
      end
    end
  end

  describe ".extension_kinds" do
    it "names the kinds an extension may add to" do
      expect(described_class.extension_kinds).to eq(%i[provider ingress gateway static_hosting])
    end
  end

  describe "#ids" do
    it "lists the built-in package managers" do
      expect(registry.ids(:package_managers)).to contain_exactly("apt", "homebrew", "pacman")
    end

    it "lists the built-in runtimes" do
      expect(registry.ids(:runtime)).to contain_exactly("docker", "podman")
    end

    it "raises for an unknown kind" do
      expect { registry.ids(:nope) }.to raise_error(described_class::Error, /unknown adapter kind/)
    end
  end

  describe "#find" do
    it { expect(registry.find(:vcs, "svn")).to be_nil }
    it { expect(registry.find(:vcs, "git")).to eq(Aethor::Adapters::Host::Vcs::Git) }
    it { expect(registry.find(:runtime, :docker)).to eq(Aethor::Adapters::Runtime::Docker) }

    it "finds an adapter an extension added" do
      allow(Aethor::Extensions).to receive(:adapters).with(:ingress).and_return([fake_ingress])
      expect(registry.find(:ingress, "fake")).to eq(fake_ingress)
    end

    it "lists the built-in ingress first, then the extension's" do
      allow(Aethor::Extensions).to receive(:adapters).with(:ingress).and_return([fake_ingress])
      expect(registry.ids(:ingress)).to eq(%w[traefik fake])
    end
  end

  describe "#default_adapter" do
    it "is the first built-in adapter" do
      expect(registry.default_adapter(:package_managers)).to eq(Aethor::Adapters::Host::PackageManagers::Homebrew)
    end

    it "raises for a kind with no built-in adapter" do
      expect { registry.default_adapter(:providers) }.to raise_error(described_class::Error, /no built-in adapter/)
    end
  end

  describe "#services" do
    it "gives the default adapter of each capability kind" do
      expect(registry.services).to eq(Aethor::Adapters::Kinds::SERVICES.map { |kind| registry.default_adapter(kind) })
    end

    it "names a module for each catalog directory, once" do
      catalog = Dir.children(File.join(REPO_ROOT, "modules"))
      expect(registry.services.map(&:module_name)).to match_array(catalog)
    end
  end

  describe "#service" do
    it { expect(registry.service("postgres")).to eq(Aethor::Adapters::Capabilities::Database::Postgres) }
    it { expect(registry.service("nope")).to be_nil }
  end

  describe "#all" do
    it { expect(registry.all(:hook_managers)).to eq([Aethor::Adapters::Host::HookManagers::Lefthook]) }
  end

  describe "#check_contract" do
    it "accepts an adapter that answers the contract" do
      expect(registry.check_contract(:ingress, fake_ingress)).to eq(fake_ingress)
    end

    it "names every missing method, in the order of the contract" do
      missing = registry.kind(:ingress).contract.join(", ")
      expect { registry.check_contract(:ingress, Class.new) }
        .to raise_error(described_class::Error, /breaks the ingress contract: missing #{Regexp.escape(missing)}\z/)
    end

    it "names only the methods the adapter lacks" do
      partial = Class.new(fake_ingress) { singleton_class.send(:undef_method, :route_labels) }
      expect { registry.check_contract(:ingress, partial) }
        .to raise_error(described_class::Error, /missing route_labels\z/)
    end
  end

  describe "Kind#extensible?" do
    it { expect(registry.kind(:ingress)).to be_extensible }
    it { expect(registry.kind(:vcs)).not_to be_extensible }
  end
end
