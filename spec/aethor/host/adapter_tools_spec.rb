# frozen_string_literal: true

require "aethor/host/adapter_tools"

RSpec.describe Aethor::Host::AdapterTools do
  let(:runtime) { "docker" }
  let(:modules) { %w[postgres traefik mkcert] }
  let(:definition) { instance_double(Aethor::Pipeline::Resolution::ResolvedDefinition, modules:) }

  def names(os_key)
    described_class.tools(os_key:).map(&:name)
  end

  before do
    allow(Aethor::Config::PackSources).to receive(:runtime_implementation).and_return(runtime)
    allow(Aethor::Config::RuntimeManager)
      .to receive_messages(name: "mise", adapter: Aethor::Adapters::Registry.find(:runtime_managers, "mise"))
    allow(Aethor::Pipeline::Resolution::Engine).to receive(:resolve_defaults).and_return(definition)
  end

  describe ".tools" do
    it "asks for Docker, mise and mkcert with the sample setup on macOS" do
      expect(names(:macos)).to eq(%w[docker mise mkcert])
    end

    it "asks for the Docker engine and its Compose plugin on Linux" do
      expect(names(:linux)).to eq(%w[docker docker-compose-plugin mise mkcert])
    end

    it "names the adapter that needs each tool" do
      expect(described_class.tools(os_key: :macos).map(&:required_by))
        .to eq(["runtime docker", "runtime manager mise", "mkcert"])
    end

    context "when the runtime is Podman" do
      let(:runtime) { "podman" }

      it "asks for Podman and podman-compose, not Docker" do
        expect(names(:macos)).to eq(%w[podman podman-compose mise mkcert])
      end
    end

    context "when the profile has no TLS module" do
      let(:modules) { %w[postgres traefik] }

      it "does not ask for mkcert" do
        expect(names(:macos)).not_to include("mkcert")
      end
    end

    context "when the profile does not resolve" do
      before do
        allow(Aethor::Pipeline::Resolution::Engine).to receive(:resolve_defaults)
          .and_raise(Aethor::Pipeline::Resolution::ResolutionError, ["broken"])
      end

      it "still asks for the runtime and the runtime manager" do
        expect(names(:macos)).to eq(%w[docker mise])
      end
    end

    context "when the runtime is unknown" do
      let(:runtime) { "other" }

      it "asks for no runtime tool" do
        expect(names(:macos)).to eq(%w[mise mkcert])
      end
    end
  end

  describe ".file_for" do
    it "is tools.yml in the directory named after the adapter's file" do
      expect(described_class.file_for(Aethor::Adapters::Runtime::Docker))
        .to end_with("lib/aethor/adapters/runtime/docker/tools.yml")
    end

    it "is nil for a class without a name" do
      expect(described_class.file_for(Class.new)).to be_nil
    end
  end

  describe ".declared" do
    it "is nil for an adapter without tools.yml" do
      expect(described_class.declared(Aethor::Adapters::Registry.service("traefik"))).to be_nil
    end

    it "lists only tools per OS in every tools.yml of the adapters" do
      files = Dir[File.expand_path("../../../lib/aethor/adapters/**/tools.yml", __dir__)]
      keys = files.flat_map { |path| YAML.safe_load_file(path).then { |raw| raw.keys + raw.fetch("tools").keys } }
      expect(keys.uniq - %w[all macos linux]).to eq(["tools"])
    end
  end
end
