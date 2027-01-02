# frozen_string_literal: true

require "aethor/pipeline/runtime/workspace_lock"

RSpec.describe Aethor::Pipeline::Runtime::WorkspaceLock::Acquisition do
  include TmpRoot

  let(:lock) { Aethor::Pipeline::Runtime::WorkspaceLock }
  let(:directory) { File.join(root, "locks") }
  let(:records) { lock::Records.new(directory, command: "aethor up") }
  let(:definition) { lock::Claim.of(:definition, :shared) }
  let(:node) { lock::Claim.of(:node, :exclusive, "cart") }

  def acquisition(*claims) = described_class.new(directory, claims, records)

  describe "#hold" do
    it "runs the block holding every lock" do
      held = acquisition(definition, node).hold do
        [definition, node].map { |claim| WorkspaceLockFiles.locked?(directory, claim) }
      end
      expect(held).to eq([true, true])
    end

    it "lets them go when the block ends" do
      acquisition(definition, node).hold { nil }
      expect([definition, node].map { |claim| WorkspaceLockFiles.locked?(directory, claim) }).to eq([false, false])
    end

    context "when the block raises" do
      before do
        acquisition(node).hold { raise "boom" }
      rescue RuntimeError
        nil
      end

      it "lets them go" do
        expect(WorkspaceLockFiles.locked?(directory, node)).to be(false)
      end
    end

    it "deletes its records when it lets go" do
      acquisition(node).hold { nil }
      expect(Dir.glob(File.join(directory, "*.holders", "*"))).to be_empty
    end

    context "when another process holds one of them" do
      before do
        acquisition(definition, node).hold { nil }
      rescue lock::Held
        nil
      end

      around do |example|
        WorkspaceLockFiles.held_elsewhere(directory, node) { example.run }
      end

      it "refuses, naming the lock and who holds it" do
        expect { acquisition(node).hold { raise "the block ran" } }
          .to raise_error(lock::Held, /holds the node cart of this workspace: aethor down cart/)
      end

      it "lets go of the ones it took before" do
        expect(WorkspaceLockFiles.locked?(directory, definition)).to be(false)
      end
    end

    it "lets two shared holds of one lock in" do
      WorkspaceLockFiles.held_elsewhere(directory, definition) do
        expect(acquisition(definition).hold { :ran }).to eq(:ran)
      end
    end

    it "refuses an exclusive hold of a lock another holds shared" do
      WorkspaceLockFiles.held_elsewhere(directory, definition) do
        expect { acquisition(lock::Claim.of(:definition, :exclusive)).hold { nil } }.to raise_error(lock::Held)
      end
    end
  end
end
