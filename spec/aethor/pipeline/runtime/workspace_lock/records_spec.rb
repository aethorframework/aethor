# frozen_string_literal: true

require "aethor/pipeline/runtime/workspace_lock"

RSpec.describe Aethor::Pipeline::Runtime::WorkspaceLock::Records do
  include TmpRoot

  subject(:records) { described_class.new(root, command: "aethor up") }

  let(:claim) { Aethor::Pipeline::Runtime::WorkspaceLock::Claim.of(:node, :exclusive, "cart") }
  let(:path) { File.join(root, "node-cart.lock.holders", Process.pid.to_s) }

  describe "#write" do
    it "records who holds the lock" do
      records.write(claim)
      expect(JSON.parse(File.read(path)))
        .to include("pid" => Process.pid, "command" => "aethor up", "mode" => "exclusive")
    end
  end

  describe "#delete" do
    it "deletes the record" do
      records.write(claim)
      records.delete(claim)
      expect(File.exist?(path)).to be(false)
    end

    it "does nothing without a record" do
      expect { records.delete(claim) }.not_to raise_error
    end
  end

  describe "#holder_of" do
    it "knows nobody without a record" do
      expect(records.holder_of(claim)).to eq(Aethor::Pipeline::Runtime::WorkspaceLock::Holder.unknown)
    end

    it "gives the holder whose process runs" do
      records.write(claim)
      expect(records.holder_of(claim)).to have_attributes(pid: Process.pid, command: "aethor up")
    end

    it "leaves out a record a process that ended left" do
      FileUtils.mkdir_p(File.dirname(path))
      File.write(File.join(File.dirname(path), "4194305"), JSON.generate(pid: 4_194_305, command: "aethor down"))
      expect(records.holder_of(claim)).to eq(Aethor::Pipeline::Runtime::WorkspaceLock::Holder.unknown)
    end
  end
end
