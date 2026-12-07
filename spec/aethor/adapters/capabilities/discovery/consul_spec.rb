# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Capabilities::Discovery::Consul do
  it_behaves_like "a capability adapter", :discovery

  it { expect(described_class.app_environment).to eq("CONSUL_HTTP_ADDR" => "http://consul:8500") }
  it { expect(described_class.host_http_address).to eq("http://127.0.0.1:8500") }
end
