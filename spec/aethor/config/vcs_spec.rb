# frozen_string_literal: true

require "aethor/config/vcs"

RSpec.describe Aethor::Config::Vcs do
  describe ".adapter" do
    it "is git while the host's file does not say" do
      expect(described_class.adapter).to eq(Aethor::Adapters::Host::Vcs::Git)
    end

    it "is the one the host's file names" do
      Aethor::Config::HostFile.default.write!("vcs", "hg")
      expect { described_class.adapter }.to raise_error(KeyError, /hg/)
    end
  end
end
