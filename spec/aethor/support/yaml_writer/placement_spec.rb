# frozen_string_literal: true

require "aethor/support/yaml_writer"

RSpec.describe Aethor::Support::YamlWriter::Placement do
  let(:lines) do
    ["build:", "  dockerfile: Dockerfile.dev"].map { |text| Aethor::Support::YamlWriter::Line.new(text:) }
  end

  describe "#put" do
    it "replaces the value of a key that is there" do
      expect(described_class.new(lines:, path: %w[build dockerfile]).put("Other").map(&:text).last)
        .to eq("  dockerfile: Other")
    end

    it "adds a key that is missing" do
      expect(described_class.new(lines:, path: %w[build workdir]).put("/app").map(&:text).last)
        .to eq("  workdir: \"/app\"")
    end
  end

  describe "#rename" do
    it "renames the path's last key" do
      expect(described_class.new(lines:, path: %w[build dockerfile]).rename("file").map(&:text).last)
        .to eq("  file: Dockerfile.dev")
    end
  end

  describe "#span" do
    it "is nil for a path that is missing" do
      expect(described_class.new(lines:, path: %w[spec]).span).to be_nil
    end
  end
end
