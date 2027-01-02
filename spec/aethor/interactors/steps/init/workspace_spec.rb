# frozen_string_literal: true

require "aethor/interactors/steps/init/workspace"

RSpec.describe Aethor::Interactors::Steps::Init::Workspace do
  let(:report) { instance_double(Aethor::Presenters::Init) }
  let(:root) { File.join(Dir.home, "acme") }

  def summary
    text = nil
    allow(report).to receive(:phase) { |_label, _context, &block| text = block.call }
    described_class.call(init_report: report)
    text
  end

  before do
    described_class.flow_steps.each { |step| allow(step).to receive(:call!) }
    allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return(Pathname(root))
    allow(Aethor::Pipeline::Pack::ActiveProfile).to receive(:local_name).and_return("default")
  end

  it "writes the host's choices, prepares the pack, then selects the profile" do
    expect(described_class.flow_steps.map { |step| step.name.delete_prefix("Aethor::Interactors::Steps::") })
      .to eq(%w[Workspace::WriteHostDefaults Workspace::Prepare Workspace::WriteDefaults Profile::Select])
  end

  it "names the product root under the home directory and the profile" do
    expect(summary).to eq("~/acme, profile default")
  end

  it "keeps a product root outside the home directory as it is" do
    allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return(Pathname("/srv/acme"))
    expect(summary).to eq("/srv/acme, profile default")
  end

  it "runs as the Workspace phase" do
    summary
    expect(report).to have_received(:phase).with("Workspace", anything)
  end

  context "when the workspace exists" do
    before do
      allow(Aethor::Pipeline::ProductRoot).to receive(:pack?).and_return(true)
      allow(Aethor::Pipeline::Runtime::WorkspaceLock).to receive(:hold).and_yield
      summary
    end

    it "asks what it asks without the workspace lock held" do
      expect(Aethor::Pipeline::Runtime::WorkspaceLock).not_to have_received(:hold)
    end
  end
end
