# frozen_string_literal: true

require "aethor/interactors/steps/init/machine"

RSpec.describe Aethor::Interactors::Steps::Init::Machine do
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

  it "chooses the package manager, installs the tools, then writes the lock" do
    namespace = Aethor::Interactors::Steps
    expect(described_class.flow_steps).to eq(
      [namespace::Workstation::PackageManager, namespace::Workstation::InstallTools, namespace::Workspace::Lock],
    )
  end

  it "says the tools are ready when nothing was missing" do
    expect(summary).to eq("host tools ready, aethor.lock up to date")
  end

  it "counts the tools it installed" do
    expect(summary(tools_installed: 2)).to eq("2 host tools installed, aethor.lock up to date")
  end
end
