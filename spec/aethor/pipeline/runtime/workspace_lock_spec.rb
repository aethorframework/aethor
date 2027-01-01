# frozen_string_literal: true

require "aethor/pipeline/runtime/workspace_lock"

RSpec.describe Aethor::Pipeline::Runtime::WorkspaceLock do
  include TmpRoot

  let(:path) { File.join(root, ".aethor", "state", "workspace.lock") }

  describe ".hold" do
    it "runs the block" do
      expect(described_class.hold(root, command: "aethor up") { :ran }).to eq(:ran)
    end

    it "holds the lock while the block runs" do
      expect(described_class.hold(root, command: "aethor up") { WorkspaceLockFiles.locked?(path) }).to be(true)
    end

    it "records who holds it" do
      recorded = described_class.hold(root, command: "aethor up") { JSON.parse(File.read(path)) }
      expect(recorded).to include("pid" => Process.pid, "command" => "aethor up")
    end

    it "lets it go when the block ends" do
      described_class.hold(root, command: "aethor up") { nil }
      expect(WorkspaceLockFiles.locked?(path)).to be(false)
    end

    it "raises what the block raised" do
      expect { described_class.hold(root, command: "aethor up") { raise "boom" } }.to raise_error("boom")
    end

    it "lets it go when the block raises" do
      described_class.hold(root, command: "aethor up") { raise "boom" }
    rescue RuntimeError
      expect(WorkspaceLockFiles.locked?(path)).to be(false)
    end

    it "lets it go for the next verb once a nested one ended" do
      described_class.hold(root, command: "aethor up") { described_class.hold(root, command: "aethor restart") { nil } }
      expect(WorkspaceLockFiles.locked?(path)).to be(false)
    end

    it "holds it once for a verb that runs another in the same process" do
      nested = described_class.hold(root, command: "aethor up") do
        described_class.hold(root, command: "aethor restart") { :nested }
      end
      expect(nested).to eq(:nested)
    end

    context "when another process holds it" do
      it "refuses at once without running the block, naming the verb that holds it" do
        WorkspaceLockFiles.held_elsewhere(path) do
          expect { described_class.hold(root, command: "aethor up") { raise "the block ran" } }
            .to raise_error(described_class::Held, /aethor down cart \(pid 4242\)/)
        end
      end

      it "says who holds it" do
        WorkspaceLockFiles.held_elsewhere(path) do
          expect { described_class.hold(root, command: "aethor up") { nil } }
            .to raise_error(having_attributes(holder: having_attributes(pid: 4242, command: "aethor down cart")))
        end
      end
    end
  end

  describe "#holder" do
    subject(:lock) { described_class.new(root, command: "aethor up") }

    it "knows nobody for a lock file that says nothing readable" do
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, "")
      expect(lock.holder).to have_attributes(pid: nil, command: nil, since: nil)
    end

    it "knows nobody when there is no lock file" do
      expect(lock.holder.pid).to be_nil
    end

    it "knows nobody for a lock file that holds no fields" do
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, "42")
      expect(lock.holder.command).to be_nil
    end

    it "leaves unknown what a lock file does not say" do
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, JSON.generate(pid: 7))
      expect(lock.holder).to have_attributes(pid: 7, command: nil)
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
      holder = described_class::Holder.new(pid: nil, command: nil, since: nil)
      expect(described_class::Held.new(holder).message).to include("workspace: aethor (pid ?)")
    end
  end
end
