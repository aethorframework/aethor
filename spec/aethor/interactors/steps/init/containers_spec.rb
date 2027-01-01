# frozen_string_literal: true

require "aethor/interactors/steps/init/containers"

RSpec.describe Aethor::Interactors::Steps::Init::Containers do
  let(:report) { instance_double(Aethor::Presenters::Init) }

  def summary(**context)
    text = nil
    allow(report).to receive(:phase) { |_label, _context, &block| text = block.call }
    described_class.call(init_report: report, **context)
    text
  end

  before do
    described_class.flow_steps.each { |step| allow(step).to receive(:call!) }
  end

  it "asks for the host changes before it starts the stack" do
    namespace = Aethor::Interactors::Steps
    expect(described_class.flow_steps)
      .to eq([namespace::Workstation::Bootstrap::Consent, namespace::Stack::SoftStart])
  end

  it "says the containers started" do
    expect(summary(stack_ready: true)).to eq("started")
  end

  it "says when they did not" do
    expect(summary).to eq("not started")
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
