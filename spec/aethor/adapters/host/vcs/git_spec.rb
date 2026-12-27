# frozen_string_literal: true

require "aethor/adapters/host/vcs/git"
require "tmpdir"

RSpec.describe Aethor::Adapters::Host::Vcs::Git do
  let(:failed) { instance_double(Process::Status, success?: false) }
  let(:ok) { instance_double(Process::Status, success?: true) }
  let(:runner) { Aethor::Support::ProcessRunner }

  it_behaves_like "a VCS adapter"

  describe ".command" do
    it "returns git" do
      expect(described_class.command).to eq("git")
    end
  end

  describe ".available?" do
    it "delegates to the command check" do
      checker = instance_double(Aethor::Support::CommandCheck, passes?: true)
      allow(Aethor::Support::CommandCheck).to receive(:new).with("git").and_return(checker)
      expect(described_class.available?).to be(true)
    end
  end

  describe ".clone" do
    subject(:clone) { described_class.clone(branch: "main", remote_url: "git@host:a/b.git", target_path: "/work/b") }

    it "clones the branch into the target path" do
      allow(Open3).to receive(:capture3).and_return(["", "", ok])
      clone
      expect(Open3).to have_received(:capture3).with("git", "clone", "-b", "main", "git@host:a/b.git", "/work/b")
    end

    it "returns false when git fails" do
      allow(Open3).to receive(:capture3).and_return(["", "", failed])
      expect(clone).to be(false)
    end
  end

  describe ".shallow_clone" do
    it "clones only the latest commit" do
      allow(Open3).to receive(:capture3).and_return(["", "", ok])
      described_class.shallow_clone(remote_url: "/src/repo", target_path: "/work/repo")
      expect(Open3).to have_received(:capture3).with("git", "clone", "--depth", "1", "/src/repo", "/work/repo")
    end
  end

  describe ".fast_forward" do
    it "pulls fast-forward only inside the clone" do
      Dir.mktmpdir do |dir|
        allow(Open3).to receive(:capture3).and_return(["", "", ok])
        described_class.fast_forward(target_path: dir)
        expect(Open3).to have_received(:capture3).with("git", "pull", "--ff-only", chdir: dir)
      end
    end

    it "returns false when the pull cannot fast-forward" do
      allow(Open3).to receive(:capture3).and_return(["", "", failed])
      expect(described_class.fast_forward(target_path: "/work/repo")).to be(false)
    end
  end

  describe ".pull" do
    before do
      allow(runner).to receive(:call).and_return(true)
    end

    it "fetches, fast-forwards, then updates submodules, in that order" do
      steps = []
      allow(runner).to receive(:call) { |*argv, **| steps << argv.drop(1).first(2) }
      described_class.pull(target_path: "/work/repo")
      expect(steps).to eq([%w[fetch --prune], %w[pull --ff-only], %w[submodule update]])
    end

    it "stops after a failed fetch" do
      allow(runner).to receive(:call).with("git", "fetch", "--prune", chdir: "/work/repo").and_return(false)
      described_class.pull(target_path: "/work/repo")
      expect(runner).not_to have_received(:call).with("git", "pull", "--ff-only", chdir: "/work/repo")
    end

    it "returns false when the submodule update fails" do
      allow(runner).to receive(:call).with("git", "submodule", any_args).and_return(false)
      expect(described_class.pull(target_path: "/work/repo")).to be(false)
    end
  end
end
