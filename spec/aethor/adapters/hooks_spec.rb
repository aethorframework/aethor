# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Hooks do
  let(:adapter) do
    Class.new do
      class << self
        def greet(name, greeting: "hello") = "#{greeting} #{name}"
      end
    end
  end

  it "calls a hook the adapter answers" do
    expect(described_class.call(adapter, :greet, "ana")).to eq("hello ana")
  end

  it "passes keyword arguments on" do
    expect(described_class.call(adapter, :greet, "ana", greeting: "hi")).to eq("hi ana")
  end

  it "returns nil for a hook the adapter does not answer" do
    expect(described_class.call(adapter, :farewell, "ana")).to be_nil
  end
end
