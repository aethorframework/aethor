# frozen_string_literal: true

require "tmpdir"
require "aethor/pipeline/doctor/checks/workstation"

RSpec.describe Aethor::Pipeline::Doctor::Checks::Workstation do
  let(:root) { Dir.mktmpdir("workstation-check") }
  let(:installer) { Aethor::Host::ToolInstaller }
  let(:docker) { Aethor::Config::Entries::Tool.new(name: "docker", required_by: "runtime docker") }
  let(:jq) { Aethor::Config::Entries::Tool.new(name: "jq") }

  before do
    FileUtils.mkdir_p(File.join(root, ".aethor"))
    allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return(root)
    allow(installer).to receive(:entries).and_return([docker, jq])
    allow(Aethor::Config::RuntimeManager).to receive(:available?).and_return(true)
  end

  after do
    FileUtils.remove_entry(root)
  end

  it "is ok when every tool is present" do
    allow(installer).to receive(:present?).and_return(true)
    expect(described_class.call.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
  end

  it "names the adapter a missing tool is for" do
    allow(installer).to receive(:present?).and_return(false)
    expect(described_class.call.message).to eq("Missing host tools: docker (for runtime docker), jq")
  end

  it "offers to install the missing tools" do
    allow(installer).to receive(:present?).and_return(false)
    expect(described_class.call.repairs).to eq([:install_tools])
  end

  it "is an error while the pack still has workstation.yml" do
    File.write(File.join(root, ".aethor", "workstation.yml"), "kind: Workstation\n")
    expect(described_class.call).to have_attributes(
      status: Aethor::Pipeline::Doctor::Schema::STATUS_ERROR,
      message: a_string_including("workstation.yml is no longer read"),
    )
  end
end
