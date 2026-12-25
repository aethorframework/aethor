# frozen_string_literal: true

require "aethor/adapters/capabilities/static_hosting/nginx"

RSpec.describe Aethor::Adapters::Capabilities::StaticHosting::Nginx do
  describe ".static_hosting_id" do
    it { expect(described_class.static_hosting_id).to eq("nginx") }
  end

  describe ".image" do
    it { expect(described_class.image).to eq("nginx:alpine") }
  end

  describe ".document_root" do
    it { expect(described_class.document_root).to eq("/usr/share/nginx/html") }
  end

  describe ".port" do
    it { expect(described_class.port).to eq(80) }
  end
end
