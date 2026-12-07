# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Capabilities::Storage::Minio do
  it_behaves_like "a capability adapter", :storage

  it { expect(described_class.display_name).to eq("MinIO") }
  it { expect([described_class.port, described_class.routed?]).to eq([9000, true]) }
  it { expect(described_class.credentials).to eq(user: "MINIO_ROOT_USER", password: "MINIO_ROOT_PASSWORD") }
end
