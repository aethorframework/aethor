# frozen_string_literal: true

require "aethor/extensions/capability_kind"

RSpec.describe Aethor::Extensions::CapabilityKind do
  let(:contract) do
    Data.define(:problem) { def errors(value) = value.is_a?(Hash) ? [] : [problem] }
      .new(problem: "must be a mapping")
  end

  it "keeps the name as a symbol" do
    expect(described_class.new(name: "docs", contract:).name).to eq(:docs)
  end

  it "puts the capability's path before each problem" do
    expect(described_class.new(name: :docs, contract:).errors("x")).to eq(["capabilities.docs.must be a mapping"])
  end

  it "has no problem when the contract finds none" do
    expect(described_class.new(name: :docs, contract:).errors({})).to eq([])
  end

  %w[Docs 9docs docs-site].each do |name|
    it "refuses the name #{name.inspect}" do
      expect { described_class.new(name:, contract:) }.to raise_error(Aethor::Extensions::Error, /must match/)
    end
  end

  %w[database gateway observability].each do |name|
    it "refuses #{name}, which aethor has" do
      expect { described_class.new(name:, contract:) }.to raise_error(Aethor::Extensions::Error, /is aethor's/)
    end
  end

  it "refuses a contract that does not answer errors" do
    expect { described_class.new(name: :docs, contract: Object.new) }
      .to raise_error(Aethor::Extensions::Error, /must respond to errors/)
  end
end
