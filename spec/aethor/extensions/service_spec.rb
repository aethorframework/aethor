# frozen_string_literal: true

require "aethor/extensions/service"

RSpec.describe Aethor::Extensions::Service do
  subject(:service) do
    described_class.new(
      name: "cart",
      display_name: "Cart",
      description: nil,
      path: "/work/cart",
      present: true,
      api_versions: [],
      valid: false,
      errors: ["bad"],
    )
  end

  describe "#present?" do
    it "answers the present value" do
      expect(service).to be_present
    end
  end

  describe "#valid?" do
    it "answers the valid value" do
      expect(service).not_to be_valid
    end
  end
end
