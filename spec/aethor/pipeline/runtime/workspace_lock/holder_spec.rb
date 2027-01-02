# frozen_string_literal: true

require "aethor/pipeline/runtime/workspace_lock"

RSpec.describe Aethor::Pipeline::Runtime::WorkspaceLock::Holder do
  include TmpRoot

  let(:path) { File.join(root, "holder") }

  describe ".read" do
    it "reads what the record says" do
      File.write(path, JSON.generate(pid: 7, command: "aethor up", mode: "shared"))
      expect(described_class.read(path)).to have_attributes(pid: 7, command: "aethor up", mode: "shared")
    end

    it "leaves unknown what the record does not say" do
      File.write(path, JSON.generate(pid: 7))
      expect(described_class.read(path)).to have_attributes(pid: 7, command: nil)
    end

    it "knows nobody for a record that says nothing readable" do
      File.write(path, "")
      expect(described_class.read(path)).to eq(described_class.unknown)
    end

    it "knows nobody for a record that holds no fields" do
      File.write(path, "42")
      expect(described_class.read(path)).to eq(described_class.unknown)
    end

    it "knows nobody without a record" do
      expect(described_class.read(path)).to eq(described_class.unknown)
    end
  end

  describe ".live" do
    it "gives the holder of a process that runs" do
      File.write(path, JSON.generate(pid: Process.pid, command: "aethor up"))
      expect(described_class.live(path)).to have_attributes(pid: Process.pid)
    end

    it "gives nothing for a process that ended" do
      File.write(path, JSON.generate(pid: 2**22 + 1, command: "aethor up"))
      expect(described_class.live(path)).to be_nil
    end

    it "deletes the record of a process that ended" do
      File.write(path, JSON.generate(pid: 2**22 + 1))
      described_class.live(path)
      expect(File.exist?(path)).to be(false)
    end
  end

  describe "#alive?" do
    it "is false when the record has no process" do
      expect(described_class.unknown).not_to be_alive
    end
  end

  describe "#rank" do
    let(:holders) do
      [
        described_class.new(pid: 1, command: nil, since: nil, mode: "shared"),
        described_class.new(pid: 2, command: nil, since: nil, mode: "exclusive"),
      ]
    end

    it "puts the exclusive holder first" do
      expect(holders.min_by(&:rank).pid).to eq(2)
    end
  end
end
