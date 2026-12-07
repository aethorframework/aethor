# frozen_string_literal: true

require "tmpdir"
require "aethor/host/runtime_trust_guidance"
require "aethor/adapters/host/runtime_managers/mise"

RSpec.describe Aethor::Host::RuntimeTrustGuidance do
  let(:mise) { Aethor::Adapters::Host::RuntimeManagers::Mise }
  let(:dir) { Dir.mktmpdir("aethor-trust-") }
  let(:repo) { instance_double(Aethor::Config::Entries::Repository, absolute_path: dir) }

  before do
    File.write(File.join(dir, "mise.toml"), "[tools]\n")
    allow(Aethor::Config::RuntimeManager).to receive_messages(adapter: mise, available?: true)
    allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:present_entries).and_return([repo])
    allow(mise).to receive_messages(untrusted?: true, trust: true)
  end

  after do
    FileUtils.remove_entry(dir)
  end

  it "lists the checkouts whose config is untrusted" do
    expect(described_class.untrusted_paths).to eq([dir])
  end

  it "asks for consent while one is untrusted" do
    expect(described_class).to be_consent_needed
  end

  it "trusts each path with the runtime manager" do
    described_class.trust_paths
    expect(mise).to have_received(:trust).with(chdir: dir)
  end

  it "names the command that trusts a path" do
    expect(described_class.trust_command("/w")).to eq("mise trust /w")
  end

  it "names the tool" do
    expect(described_class.tool_name).to eq("mise")
  end

  context "with a runtime manager that does not ask for trust" do
    before do
      allow(Aethor::Config::RuntimeManager).to receive(:adapter).and_return(Class.new)
    end

    it { expect(described_class.untrusted_paths).to eq([]) }
  end

  context "with a checkout that has no config" do
    before do
      FileUtils.rm_f(File.join(dir, "mise.toml"))
    end

    it { expect(described_class.untrusted_paths).to eq([]) }
  end
end
