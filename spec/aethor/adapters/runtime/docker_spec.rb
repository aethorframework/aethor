# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Runtime::Docker do
  it_behaves_like "a runtime adapter"

  it { expect(described_class.runtime_id).to eq(:docker) }
  it { expect(described_class.cli_name).to eq("docker") }
  it { expect(described_class.dependents).to eq([described_class::Engine, described_class::Compose]) }
end
