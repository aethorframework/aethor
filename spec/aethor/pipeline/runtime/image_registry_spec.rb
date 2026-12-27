# frozen_string_literal: true

require "aethor/pipeline/runtime/image_registry"

RSpec.describe Aethor::Pipeline::Runtime::ImageRegistry do
  it "holds where a runtime pulls unqualified names" do
    registry = described_class.new(host: "registry.test", aliases: [], library: nil, manifest_types: [])
    expect(registry.host).to eq("registry.test")
  end
end
