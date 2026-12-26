# frozen_string_literal: true

require "aethor/adapters/capabilities/ingress/edge"

RSpec.describe Aethor::Adapters::Capabilities::Ingress::Edge do
  describe "::Mounts" do
    it "adds no extra hosts by default" do
      expect(described_class::Mounts.new(certs_dir: "/certs").extra_hosts).to eq([])
    end

    it "has no listeners by default" do
      expect(described_class::Mounts.new(certs_dir: "/certs").listeners).to eq({})
    end
  end

  describe "::Routes" do
    it "routes no host by name by default" do
      expect(described_class::Routes.new.by_name).to eq({})
    end

    describe "#terminates?" do
      it "is false with no terminated hosts" do
        expect(described_class::Routes.new(terminated_address: "host:1")).not_to be_terminates
      end

      it "is false with no address for them" do
        expect(described_class::Routes.new(terminated: ["console.test"])).not_to be_terminates
      end

      it "is true with hosts and an address" do
        expect(described_class::Routes.new(terminated: ["console.test"], terminated_address: "host:1"))
          .to be_terminates
      end
    end
  end
end
