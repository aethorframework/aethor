# frozen_string_literal: true

require "aethor/config/runtime_manager"

RSpec.describe Aethor::Config::RuntimeManager do
  describe ".name" do
    it "is the one the host's file names" do
      Aethor::Config::HostFile.default.write!("runtime_manager", "mise")
      expect(described_class.host_choice).to eq("mise")
    end

    it "is the one local.yml names while the host's file does not say", :without_host_file do
      allow(Aethor::Config::PackSources).to receive(:runtime_manager).with("/w/local.yml").and_return("asdf")
      expect(described_class.name("/w/local.yml")).to eq("asdf")
    end
  end

  describe ".host_adapter" do
    it "is the default outside a workspace while the host's file does not say", :without_host_file do
      expect(described_class.host_adapter).to eq(Aethor::Adapters::Host::RuntimeManagers::Mise)
    end

    it "refuses a name no adapter has" do
      Aethor::Config::HostFile.default.write!("runtime_manager", "asdf")
      expect { described_class.host_adapter }.to raise_error(KeyError, /asdf/)
    end
  end
end
