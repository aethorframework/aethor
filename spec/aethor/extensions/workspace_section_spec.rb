# frozen_string_literal: true

require "aethor/extensions/workspace_section"

RSpec.describe Aethor::Extensions::WorkspaceSection do
  let(:contract) do
    Data.define(:problem) { def errors(value) = value.is_a?(Hash) ? [] : [problem] }
      .new(problem: "must be a mapping")
  end

  it "keeps the name as a symbol" do
    expect(described_class.new(name: "docs", contract:).name).to eq(:docs)
  end

  it "puts the name of the section before each problem" do
    expect(described_class.new(name: :docs, contract:).errors("x")).to eq(["docs.must be a mapping"])
  end

  it "has no problem when the contract finds none" do
    expect(described_class.new(name: :docs, contract:).errors({})).to eq([])
  end

  %w[Docs 9docs docs-site].each do |name|
    it "refuses the name #{name.inspect}" do
      expect { described_class.new(name:, contract:) }.to raise_error(Aethor::Extensions::Error, /must match/)
    end
  end

  %w[apiVersion kind metadata services].each do |name|
    it "refuses #{name}, which aethor owns" do
      expect { described_class.new(name:, contract:) }.to raise_error(Aethor::Extensions::Error, /owned by aethor/)
    end
  end

  it "refuses a contract that does not answer errors" do
    expect { described_class.new(name: :docs, contract: Object.new) }
      .to raise_error(Aethor::Extensions::Error, /must respond to errors/)
  end
end
