# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Pack::SkippedServices do
  include_context "with a seeded pack"

  it "skips nothing by default" do
    expect(described_class.names(root)).to be_empty
  end

  it "reads the services this machine leaves out" do
    Aethor::Pipeline::Pack::MachineSkip.add(root, %w[app pay])
    expect(described_class.names(root)).to eq(%w[app pay])
  end

  it "leaves the skipped services out of the workspace the pack loads" do
    Aethor::Pipeline::Pack::MachineSkip.add(root, %w[app])
    expect(Aethor::Pipeline::Pack::Loader.load(root).workspace.services).to be_empty
  end

  context "with a workspace.yml that declares no capabilities" do
    before do
      make_bare_pack
    end

    it "skips nothing, leaving the refusal to the configuration's parser" do
      expect(described_class.names(root)).to be_empty
    end
  end
end
