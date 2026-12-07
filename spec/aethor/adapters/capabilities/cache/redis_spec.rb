# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Capabilities::Cache::Redis do
  it_behaves_like "a capability adapter", :cache

  it { expect(described_class.module_name).to eq("redis") }
  it { expect(described_class.credentials).to be_nil }
end
