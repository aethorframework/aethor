# frozen_string_literal: true

RSpec.describe Aethor::Extensions::Policies do
  it "defaults installation_binding to true" do
    expect(described_class::DEFAULTS.fetch(:installation_binding)).to be(true)
  end

  it "defaults host_ports to true" do
    expect(described_class::DEFAULTS.fetch(:host_ports)).to be(true)
  end

  it "resolves to the default without overrides" do
    expect(described_class.resolve(:installation_binding, [{}])).to be(true)
  end

  it "resolves to the last override" do
    overrides = [{ installation_binding: false }, {}]
    expect(described_class.resolve(:installation_binding, overrides)).to be(false)
  end

  it "refuses an unknown name" do
    expect { described_class.resolve(:other, []) }.to raise_error(Aethor::Extensions::Error, /unknown policy/)
  end
end
