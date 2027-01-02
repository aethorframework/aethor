# frozen_string_literal: true

require "aethor/interactors/commands/workspace/remove"

RSpec.describe Aethor::Interactors::Commands::Workspace::Remove do
  def plan = Aethor::Interactors::Steps::Workspace::PlanRemoval

  def remove_service = Aethor::Interactors::Steps::Stack::RemoveService

  def steps
    [
      Aethor::Interactors::Steps::Stack::RemoveService,
      Aethor::Interactors::Steps::Workspace::DropRepository,
      Aethor::Interactors::Steps::Stack::Refresh,
      Aethor::Interactors::Steps::Repositories::DeleteClone,
    ]
  end

  before do
    [plan, *steps].each { |step| allow(step).to receive(:call!) }
  end

  it "removes its container while the stack has it, drops it, renders again, then deletes" do
    expect(described_class::REMOVE).to eq(steps)
  end

  it "checks the service and asks before anything changes" do
    described_class.call(name: "cart")
    expect(plan).to have_received(:call!)
  end

  it "stops when the question is declined" do
    allow(plan).to receive(:call!) { |context| context.fail!(halted: true) }
    described_class.call(name: "cart")
    expect(remove_service).not_to have_received(:call!)
  end

  context "when another verb holds the workspace lock" do
    before do
      allow(Aethor::Pipeline::ProductRoot).to receive(:pack?).and_return(true)
      holder = Aethor::Pipeline::Runtime::WorkspaceLock::Holder.new(
        pid: 4242,
        command: "aethor sync",
        since: nil,
        mode: nil,
      )
      allow(Aethor::Pipeline::Runtime::WorkspaceLock)
        .to receive(:hold)
        .and_raise(Aethor::Pipeline::Runtime::WorkspaceLock::Held.new(holder))
    end

    it "has asked its question already" do
      described_class.call(name: "cart")
      expect(plan).to have_received(:call!)
    end
  end

  it_behaves_like "a verb that holds the workspace lock" do
    let(:act) { -> { described_class.call(name: "cart") } }
    let(:writer) { remove_service }
    let(:write) { :call! }
  end

  context "with --delete" do
    let(:act) { -> { described_class.call(name: "cart", service: "cart", options: { delete: true }) } }

    it_behaves_like "a verb that takes the lock", level: :checkout, name: "cart", mode: :exclusive
    it_behaves_like "a verb that takes the lock", level: :definition, mode: :exclusive
  end
end
