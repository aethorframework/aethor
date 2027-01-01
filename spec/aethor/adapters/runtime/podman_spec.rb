# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Runtime::Podman do
  it_behaves_like "a runtime adapter"

  it { expect(described_class.runtime_id).to eq(:podman) }
  it { expect(described_class.cli_name).to eq("podman") }
  it { expect(described_class.dependents).to eq([described_class::Engine, described_class::Compose]) }
  it { expect(described_class.image_registry).to eq(Aethor::Adapters::Runtime::DockerHub::REGISTRY) }

  it "has an engine aethor does not start" do
    expect(described_class.engine).to have_attributes(consent_needed?: false, socket_guidance: nil)
  end

  it "reads podman-compose's names too" do
    expect(described_class.compose_files).to include("podman-compose.yaml", "docker-compose.yml")
  end

  it "cannot say the hashes of a Compose file, so drift is not checked" do
    expect(described_class.config_hashes("/w/render/compose.yml")).to be_nil
  end

  it "prunes nothing" do
    expect(described_class.prune_build_history).to eq(:skipped)
  end
end
