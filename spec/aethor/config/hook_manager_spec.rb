# frozen_string_literal: true

require "aethor/config/hook_manager"

RSpec.describe Aethor::Config::HookManager do
  describe ".adapter" do
    it "is the default adapter while the host's file does not say" do
      expect(described_class.adapter).to eq(Aethor::Adapters::Host::HookManagers::Lefthook)
    end

    it "is the one the host's file names" do
      Aethor::Config::HostFile.default.write!("hook_manager", "lefthook")
      expect(described_class.name).to eq("lefthook")
    end

    it "refuses a name no adapter has" do
      Aethor::Config::HostFile.default.write!("hook_manager", "husky")
      expect { described_class.adapter }.to raise_error(KeyError, /husky/)
    end
  end
end
