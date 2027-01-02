# frozen_string_literal: true

require "aethor/pipeline/runtime/workspace_lock"

RSpec.describe Aethor::Pipeline::Runtime::WorkspaceLock do
  include TmpRoot

  let(:directory) { WorkspaceLockFiles.directory(root) }
  let(:definition) { described_class::Claim.of(:definition, :shared) }
  let(:node) { described_class::Claim.of(:node, :exclusive, "cart") }
  let(:exclusive) { described_class::Claim.of(:definition, :exclusive) }

  def hold(*claims, &) = described_class.hold(root, claims, command: "aethor up", &)

  describe ".hold" do
    it "runs the block" do
      expect(hold(definition) { :ran }).to eq(:ran)
    end

    it "holds the locks while the block runs" do
      expect(hold(definition, node) { WorkspaceLockFiles.locked?(directory, node) }).to be(true)
    end

    it "lets them go when the block ends" do
      hold(definition, node) { nil }
      expect(WorkspaceLockFiles.locked?(directory, node)).to be(false)
    end

    it "raises what the block raised" do
      expect { hold(node) { raise "boom" } }.to raise_error("boom")
    end

    it "holds a lock once for a verb that runs another in the same process" do
      nested = hold(node) { hold(node, definition) { WorkspaceLockFiles.locked?(directory, node) } }
      expect(nested).to be(true)
    end

    it "lets what only the nested verb took go when it ends" do
      hold(node) { hold(definition) { nil } }
      expect(WorkspaceLockFiles.locked?(directory, definition)).to be(false)
    end

    it "keeps what the outer verb holds when the nested one ends" do
      held = hold(node) do
        hold(node) { nil }
        WorkspaceLockFiles.locked?(directory, node)
      end
      expect(held).to be(true)
    end

    it "refuses a nested exclusive claim of a lock the outer verb holds shared" do
      expect { hold(definition) { hold(described_class::Claim.of(:definition, :exclusive)) { nil } } }
        .to raise_error(described_class::Upgrade)
    end

    context "when another process holds one of them" do
      it "refuses at once without running the block, naming the lock and the verb that holds it" do
        WorkspaceLockFiles.held_elsewhere(directory, node) do
          expect { hold(node) { raise "the block ran" } }
            .to raise_error(described_class::Held, /holds the node cart of this workspace: aethor down cart/)
        end
      end

      it "says who holds it and what was refused" do
        WorkspaceLockFiles.held_elsewhere(directory, node) do
          expect { hold(node) { nil } }
            .to raise_error(having_attributes(claim: node, holder: having_attributes(command: "aethor down cart")))
        end
      end

      it "runs a verb that needs another lock" do
        WorkspaceLockFiles.held_elsewhere(directory, node) do
          expect(hold(described_class::Claim.of(:node, :exclusive, "pay")) { :ran }).to eq(:ran)
        end
      end
    end

    context "when another process holds the same lock shared" do
      it "lets a shared claim in" do
        WorkspaceLockFiles.held_elsewhere(directory, definition) { expect(hold(definition) { :ran }).to eq(:ran) }
      end

      it "refuses an exclusive claim" do
        WorkspaceLockFiles.held_elsewhere(directory, definition) do
          expect { hold(exclusive) { nil } }.to raise_error(described_class::Held)
        end
      end
    end
  end

  describe ".invocation" do
    it "gives the command as a person reads it" do
      expect(described_class.invocation(%w[down cart])).to eq("aethor down cart")
    end

    it "leaves out the option that names the workspace" do
      expect(described_class.invocation(%w[up -w /w/cart --verbose])).to eq("aethor up --verbose")
    end

    it "leaves out its long form" do
      expect(described_class.invocation(%w[--workspace /w/cart restart])).to eq("aethor restart")
    end
  end

  describe "::Held" do
    it "names an aethor it does not know" do
      expect(described_class::Held.new(described_class::Holder.unknown).message)
        .to include("workspace: aethor (pid ?)")
    end
  end
end
