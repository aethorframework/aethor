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
end
