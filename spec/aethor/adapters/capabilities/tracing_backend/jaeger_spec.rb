# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Capabilities::TracingBackend::Jaeger do
  it_behaves_like "a capability adapter", :tracing_backend

  it { expect([described_class.port, described_class.routed?]).to eq([16_686, false]) }
end
