# frozen_string_literal: true

require "aethor/interactors/steps/targets/summary"

RSpec.describe Aethor::Interactors::Steps::Targets::Summary do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil, say: nil) }
  let(:edge) { Struct.new(:name, :report).new("edge", edge_report) }
  let(:docs) { Struct.new(:name, :report).new("docs", docs_report) }

  let(:edge_report) do
    Aethor::Extensions::TargetReport.new(state: :running, summary: "edge is running", healthy: true)
  end

  let(:docs_report) do
    Aethor::Extensions::TargetReport.new(state: :stale, summary: "docs is stale", healthy: false)
  end

  before do
    allow(Aethor::Extensions).to receive(:targets).and_return([edge, docs])
  end

  it "says each target's summary" do
    described_class.call(shell:)
    expect(shell).to have_received(:say_status).with(:running, "edge is running", :green)
  end

  it "says an unhealthy one in yellow" do
    described_class.call(shell:)
    expect(shell).to have_received(:say_status).with(:stale, "docs is stale", :yellow)
  end

  it "prints no detail" do
    described_class.call(shell:)
    expect(shell).not_to have_received(:say)
  end

  it "never fails the status" do
    expect(described_class.call(shell:)).to be_success
  end
end
