# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Capabilities::Service do
  let(:adapter) do
    Class.new(described_class) do
      class << self
        def module_name = "tool"
      end
    end
  end

  it "asks a subclass to name its module" do
    expect { described_class.module_name }.to raise_error(NotImplementedError)
  end

  it "says nothing by default" do
    expect([adapter.port, adapter.routed?, adapter.credentials, adapter.healthcheck_test("u")])
      .to eq([nil, false, nil, nil])
  end

  it "capitalizes the module for its display name" do
    expect(adapter.display_name).to eq("Tool")
  end
end
