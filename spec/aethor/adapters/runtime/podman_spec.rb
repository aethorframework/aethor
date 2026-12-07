# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Runtime::Podman do
  it_behaves_like "a runtime adapter"

  it { expect(described_class.runtime_id).to eq(:podman) }
  it { expect(described_class.cli_name).to eq("podman") }
  it { expect(described_class.dependents).to eq([described_class::Engine, described_class::Compose]) }
end
