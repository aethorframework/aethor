# frozen_string_literal: true

require "aethor/interactors/steps/apps/new"

RSpec.describe Aethor::Interactors::Steps::Apps::New do
  def scaffold = described_class::SCAFFOLD

  def append = Aethor::Interactors::Steps::Workspace::AppendRepository

  before do
    [scaffold, *described_class::RECORD].each { |step| allow(step).to receive(:call!) }
  end

  it "scaffolds the service, records it, refreshes the image, links the skills, then finishes" do
    expect(described_class::RECORD.map { |step| step.name.split("::").last })
      .to eq(%w[AppendRepository RefreshImage Skills NewFinish])
  end

  context "when another verb holds the workspace lock" do
    before do
      allow(Aethor::Pipeline::ProductRoot).to receive(:pack?).and_return(true)
      holder = Aethor::Pipeline::Runtime::WorkspaceLock::Holder.new(
        pid: 4242,
        command: "aethor up",
        since: nil,
        mode: nil,
      )
      allow(Aethor::Pipeline::Runtime::WorkspaceLock)
        .to receive(:hold)
        .and_raise(Aethor::Pipeline::Runtime::WorkspaceLock::Held.new(holder))
      described_class.call
    end

    it "has scaffolded the service already, as the scaffold asks what it asks first" do
      expect(scaffold).to have_received(:call!)
    end

    it "records nothing" do
      expect(append).not_to have_received(:call!)
    end
  end

  it_behaves_like "a verb that holds the workspace lock" do
    let(:act) { -> { described_class.call } }
    let(:writer) { append }
    let(:write) { :call! }
  end
end
