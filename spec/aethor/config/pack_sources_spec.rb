# frozen_string_literal: true

require "tmpdir"
require "aethor/config/pack_sources"

RSpec.describe Aethor::Config::PackSources do
  let(:dir) { Dir.mktmpdir("pack-sources") }
  let(:path) { File.join(dir, ".aethor", "local.yml") }

  # The local.yml of an earlier release, in a pack whose workspace.yml declares no capabilities.
  def local(host)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, { "host" => host }.to_yaml)
    path
  end

  after do
    FileUtils.remove_entry(dir)
  end

  describe ".host_tools" do
    let(:tools) do
      {
        "all" => [{ "name" => "mkcert" }],
        "macos" => [{ "name" => "docker" }],
        "linux" => [{ "name" => "podman" }],
      }
    end

    it "reads the tools of every OS and those of the current one, from host: in local.yml" do
      expect(described_class.host_tools(local("tools" => tools), os_key: :macos).map(&:name)).to eq(%w[mkcert docker])
    end

    it "reads no tool when host: has none" do
      expect(described_class.host_tools(local({}), os_key: :linux)).to be_empty
    end
  end

  describe ".runtime_manager" do
    it "reads host.runtime_manager" do
      expect(described_class.runtime_manager(local("runtime_manager" => "other"))).to eq("other")
    end

    it "falls back to the default without one" do
      expect(described_class.runtime_manager(local({}))).to eq(described_class::RUNTIME_MANAGER_DEFAULT)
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

  describe "the packaged defaults" do
    it "lists no extra tool: the adapters declare the ones they need" do
      default = Aethor::Pipeline::Pack::Paths.local_configuration_path(dir)
      expect(described_class.host_tools(default, os_key: :macos)).to be_empty
    end

    it "reads the runtime of the packaged default" do
      expect(described_class.runtime_implementation(Aethor::Pipeline::Pack::Paths.local_configuration_path(dir)))
        .to eq("docker")
    end

    it "names mise as the runtime manager" do
      expect(described_class.runtime_manager(Aethor::Pipeline::Pack::Paths.local_configuration_path(dir)))
        .to eq("mise")
    end
  end
end
