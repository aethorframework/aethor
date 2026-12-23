# frozen_string_literal: true

require "aethor/extensions/pack_files"

RSpec.describe Aethor::Extensions::PackFiles do
  describe ".validate" do
    it "returns the names as strings" do
      expect(described_class.validate([:"api.yml", "site_two.yml"])).to eq(%w[api.yml site_two.yml])
    end

    it "strips blanks around a name" do
      expect(described_class.validate([" api.yml "])).to eq(["api.yml"])
    end

    ["Api.yml", "api.yaml", "api", "9api.yml", "dir/api.yml", "../api.yml", ".yml", ""].each do |name|
      it "refuses #{name.inspect}" do
        expect { described_class.validate([name]) }.to raise_error(Aethor::Extensions::Error, /must match/)
      end
    end

    %w[workspace.yml local.yml workstation.yml].each do |name|
      it "refuses #{name}, which aethor owns" do
        expect { described_class.validate([name]) }.to raise_error(Aethor::Extensions::Error, /owned by aethor/)
      end
    end
  end
end
