# frozen_string_literal: true

require "tmpdir"
require "aethor/config/pack_sources"

RSpec.describe Aethor::Config::PackSources do
  let(:dir) { Dir.mktmpdir("pack-sources") }
  let(:path) { File.join(dir, ".aethor", "local.yml") }

  # A pack whose workspace.yml declares no capabilities, on the host's file of the example.
  def contract
    FileUtils.mkdir_p(File.dirname(path))
    File.write(File.join(dir, ".aethor", "workspace.yml"), { "capabilities" => {} }.to_yaml)
    path
  end

  after do
    FileUtils.remove_entry(dir)
  end

  describe ".host_tools" do
    it "reads none from the configuration: the adapters declare the tools they need" do
      expect(described_class.host_tools(contract, os_key: :macos)).to be_empty
    end
  end

  describe ".tools_for" do
    let(:tools) do
      { all: [{ name: "mkcert" }], macos: [{ name: "docker" }], linux: [{ name: "podman" }] }
    end

    it "takes the tools of every OS and those of the current one" do
      expect(described_class.tools_for(tools, os_key: :macos).map(&:name)).to eq(%w[mkcert docker])
    end
  end

  describe ".runtime_manager" do
    it "reads the one host.yml chooses" do
      Aethor::Config::HostFile.default.write!("runtime_manager", "other")
      expect(described_class.runtime_manager(contract)).to eq("other")
    end
  end

  describe "services.skip" do
    include_context "with a seeded pack"

    def skip(*names)
      Aethor::Pipeline::Pack::MachineSkip.add(root, names)
    end

    around do |example|
      CommunitySpecHelpers::EnvScope.new.with("AETHOR_ALLOW_TEMP_PRODUCT_ROOT" => "1") do
        Aethor::Pipeline::ProductRoot.with_explicit(root) { example.run }
      end
    end

    it "lists every service of workspace.yml when none is skipped" do
      expect(described_class.repositories.map(&:name)).to eq(%w[app])
    end

    it "leaves the skipped services out of the repositories" do
      skip("app")
      expect(described_class.repositories).to be_empty
    end

    it "names the skipped services workspace.yml declares" do
      skip("app", "unknown")
      expect(described_class.declared_skipped_services).to eq(%w[app])
    end

    it "names none when nothing is skipped" do
      expect(described_class.declared_skipped_services).to be_empty
    end
  end

  describe "a workspace.yml and the host's file" do
    before do
      FileUtils.mkdir_p(File.dirname(path))
      File.write(File.join(dir, ".aethor", "workspace.yml"), { "capabilities" => {} }.to_yaml)
    end

    it "lists no extra tool: the adapters declare the ones they need" do
      default = Aethor::Pipeline::Pack::Paths.local_configuration_path(dir)
      expect(described_class.host_tools(default, os_key: :macos)).to be_empty
    end

    it "reads the runtime host.yml chooses" do
      expect(described_class.runtime_implementation(Aethor::Pipeline::Pack::Paths.local_configuration_path(dir)))
        .to eq("docker")
    end

    it "names mise as the runtime manager" do
      expect(described_class.runtime_manager(Aethor::Pipeline::Pack::Paths.local_configuration_path(dir)))
        .to eq("mise")
    end
  end
end
