# frozen_string_literal: true

RSpec.describe Aethor::Extensions::ConfigurationKind do
  let(:factory) { described_class::Factory }

  def build(**overrides)
    factory.build(**FakeConfigurationKind.attributes(**overrides))
  end

  it "builds a kind from valid attributes" do
    expect(build.name).to eq(:fake)
  end

  it "normalizes a string name to a symbol" do
    expect(build(name: "fake").name).to eq(:fake)
  end

  it "keeps the directory" do
    expect(build.directory).to eq("extra")
  end

  it "exposes name and directory as uniqueness keys" do
    expect(build.keys).to eq([:fake, "extra"])
  end

  it "rejects the reserved name" do
    expect { build(name: :local) }.to raise_error(Aethor::Extensions::Error, /name is reserved/)
  end

  it "rejects the directory of the state" do
    expect { build(directory: "state") }.to raise_error(Aethor::Extensions::Error, /directory is reserved/)
  end

  it "rejects an invalid directory" do
    expect { build(directory: "../x") }.to raise_error(Aethor::Extensions::Error, /directory is invalid/)
  end

  it "rejects a contract without validate and build" do
    expect { build(contract: Object.new) }
      .to raise_error(Aethor::Extensions::Error, /contract must respond to validate, build/)
  end

  it "rejects a resolver without call" do
    expect { build(resolver: Object.new) }.to raise_error(Aethor::Extensions::Error, /resolver must respond to call/)
  end

  it "rejects a missing attribute" do
    attributes = FakeConfigurationKind.attributes.except(:inventory)
    expect { factory.build(**attributes) }.to raise_error(Aethor::Extensions::Error, /invalid configuration kind/)
  end
end
