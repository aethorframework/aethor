# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Capabilities::Mail::Mailpit do
  it_behaves_like "a capability adapter", :mail

  it { expect([described_class.port, described_class.routed?]).to eq([8025, true]) }
end
