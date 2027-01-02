# frozen_string_literal: true

require "aethor/interactors/commands/local/up"

RSpec.describe Aethor::Interactors::Commands::Local::Up do
  def start = Aethor::Interactors::Steps::Stack::Start

  def apply = Aethor::Interactors::Steps::Reconcile::Apply

  before do
    [start, apply].each { |step| allow(step).to receive(:call!) }
  end

  context "when starting the whole stack" do
    before do
      described_class.call(service: nil)
    end

    it "starts the stack" do
      expect(start).to have_received(:call!)
    end

    it "applies the local reconcile plan" do
      expect(apply).to have_received(:call!)
    end
  end

  context "when starting one application" do
    before do
      described_class.call(service: "cart")
    end

    it "starts that application" do
      expect(start).to have_received(:call!).with(having_attributes(service: "cart"))
    end

    it "does not apply the plan" do
      expect(apply).not_to have_received(:call!)
    end
  end

  context "when the stack does not start" do
    before do
      allow(start).to receive(:call!) { |context| context.fail!(error: "unable to start") }
    end

    it "fails with the start error" do
      expect(described_class.call.error).to eq("unable to start")
    end

    it "does not apply the plan" do
      described_class.call
      expect(apply).not_to have_received(:call!)
    end
  end

  it_behaves_like "a verb that holds the workspace lock" do
    let(:act) { -> { described_class.call(service: nil) } }
    let(:writer) { start }
    let(:write) { :call! }
  end

  context "when starting one service" do
    let(:act) { -> { described_class.call(service: "cart") } }

    it_behaves_like "a verb that takes the lock", level: :node, name: "cart", mode: :exclusive
    it_behaves_like "a verb that takes the lock", level: :definition, mode: :shared
    it_behaves_like "a verb that takes the lock", level: :checkout, name: "cart", mode: :shared
  end
end
