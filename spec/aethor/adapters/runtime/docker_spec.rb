# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Runtime::Docker do
  let(:runner) { Aethor::Support::ProcessRunner }

  it_behaves_like "a runtime adapter"

  it { expect(described_class.runtime_id).to eq(:docker) }
  it { expect(described_class.cli_name).to eq("docker") }
  it { expect(described_class.dependents).to eq([described_class::Engine, described_class::Compose]) }
  it { expect(described_class.engine).to eq(described_class::DockerEngine) }
  it { expect(described_class.image_registry).to eq(Aethor::Adapters::Runtime::DockerHub::REGISTRY) }

  describe ".compose_files" do
    it "reads Docker's older names after the specification's" do
      expect(described_class.compose_files.last(2)).to eq(%w[docker-compose.yml docker-compose.yaml])
    end
  end

  describe ".socket" do
    it "is the socket of the active context" do
      allow(described_class::ContextSocket).to receive(:resolve).and_return("/run/user/1000/docker.sock")
      expect(described_class.socket).to eq("/run/user/1000/docker.sock")
    end
  end

  describe ".prune_build_cache" do
    it "prunes the unused BuildKit cache" do
      allow(runner).to receive(:call).with("docker", "builder", "prune", "-f").and_return(true)
      expect(described_class.prune_build_cache).to eq(:pruned)
    end

    it "fails when the prune fails" do
      allow(runner).to receive(:call).and_return(false)
      expect(described_class.prune_build_cache).to eq(:failed)
    end
  end

  describe ".prune_build_history" do
    it "removes the build history of the workspace's apps" do
      allow(described_class::BuildHistoryPruner).to receive(:prune).with(runtime_name: "docker").and_return(:skipped)
      expect(described_class.prune_build_history).to eq(:skipped)
    end
  end
end
