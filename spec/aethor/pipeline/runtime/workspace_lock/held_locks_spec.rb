# frozen_string_literal: true

require "aethor/pipeline/runtime/workspace_lock"

RSpec.describe Aethor::Pipeline::Runtime::WorkspaceLock::HeldLocks do
  subject(:held) { described_class.new }

  let(:definition) { WorkspaceClaimSummary.claim(:definition, :shared) }
  let(:exclusive_definition) { WorkspaceClaimSummary.claim(:definition, :exclusive) }
  let(:render) { WorkspaceClaimSummary.claim(:render, :exclusive) }
  let(:node) { WorkspaceClaimSummary.claim(:node, :exclusive, "cart") }

  describe ".of" do
    it "is the same for a workspace every time" do
      first = described_class.of("/w/cart")
      expect(described_class.of("/w/cart")).to be(first)
    end

    it "is another for another workspace" do
      expect(described_class.of("/w/cart")).not_to be(described_class.of("/w/pay"))
    end
  end

  describe "#missing" do
    it "gives every claim when nothing is held, in the order they are taken" do
      expect(held.missing([node, definition])).to eq([definition, node])
    end

    it "gives one claim for a lock asked twice, the exclusive one" do
      expect(held.missing([definition, exclusive_definition])).to eq([exclusive_definition])
    end

    it "leaves out what is held" do
      held.add([definition])
      expect(held.missing([definition, render])).to eq([render])
    end

    it "leaves out a shared claim of a lock held exclusive" do
      held.add([exclusive_definition])
      expect(held.missing([definition])).to be_empty
    end

    it "refuses an exclusive claim of a lock held shared" do
      held.add([definition])
      expect { held.missing([exclusive_definition]) }.to raise_error(Aethor::Pipeline::Runtime::WorkspaceLock::Upgrade)
    end
  end

  describe "#remove" do
    it "makes a claim missing again" do
      held.add([render])
      held.remove([render])
      expect(held.missing([render])).to eq([render])
    end
  end
end
