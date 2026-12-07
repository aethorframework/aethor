# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Hooks do
  let(:adapter) do
    Class.new do
      class << self
        def greet(name) = "hello #{name}"
      end
    end
  end

  it "calls a hook the adapter answers" do
    expect(described_class.call(adapter, :greet, "ana")).to eq("hello ana")
  end

  it "returns nil for a hook the adapter does not answer" do
    expect(described_class.call(adapter, :farewell, "ana")).to be_nil
  end
end
