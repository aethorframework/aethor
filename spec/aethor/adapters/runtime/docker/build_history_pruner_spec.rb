# frozen_string_literal: true

require "tmpdir"
require "aethor/adapters/runtime/docker/build_history_pruner"

RSpec.describe Aethor::Adapters::Runtime::Docker::BuildHistoryPruner do
  let(:dir) { Dir.mktmpdir("aethor-history-") }

  def runner = Aethor::Support::ProcessRunner

  def captured(stdout) = runner::CaptureResult.new(success: true, stdout:, stderr: "")

  # Pretends the engine knows two local records and one matching global record.
  def stub_history(
    local: "ref-a\n\nref-b\n",
    global: JSON.generate(
      [
        { "ID" => "ref-c", "Name" => "cart/Dockerfile.dev" },
        { "ID" => "other", "Name" => "x" },
      ]
    )
  )
    allow(runner).to receive(:capture) { |*args, **| captured(args.include?("--local") ? local : global) }
  end

  before do
    File.write(File.join(dir, "Dockerfile.dev"), "FROM scratch\n")
    entry = instance_double(
      Aethor::Config::Entries::Repository,
      name: "cart",
      directory_name: "cart",
      absolute_path: dir,
    )
    allow(Aethor::Workspace::Repositories::RepositoryInstaller).to receive(:present_entries).and_return([entry])
    allow(runner).to receive(:call).and_return(true)
    stub_history
  end

  after do
    FileUtils.remove_entry(dir)
  end

  it "removes the local and the matching global records" do
    described_class.prune(runtime_name: "docker")
    expect(runner).to have_received(:call).with("docker", "buildx", "history", "rm", "ref-a", "ref-b", "ref-c")
  end

  it "reports :pruned" do
    expect(described_class.prune(runtime_name: "docker")).to eq(:pruned)
  end

  it "reports :failed when the removal fails" do
    allow(runner).to receive(:call).and_return(false)
    expect(described_class.prune(runtime_name: "docker")).to eq(:failed)
  end

  it "reports :skipped when no record matches" do
    stub_history(local: "", global: "not json")
    expect(described_class.prune(runtime_name: "docker")).to eq(:skipped)
  end

  describe "ManagedRepo" do
    subject(:repo) do
      described_class::ManagedRepo.new(
        alias_name: "cart",
        basename: "api",
        path: "/x",
        dockerfile_dev: "Dockerfile.dev",
      )
    end

    it { expect(repo.history_names).to eq(%w[cart/Dockerfile.dev api/Dockerfile.dev]) }
    it { expect(repo.matches_history_name?("api/Dockerfile.dev")).to be(true) }
    it { expect(repo.matches_history_name?("work/api/Dockerfile.dev")).to be(true) }
    it { expect(repo.matches_history_name?("  ")).to be(false) }
  end
end
