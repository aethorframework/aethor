# frozen_string_literal: true

require_relative "../../../dev/move/paths"

RSpec.describe Dev::Move::Paths do
  describe ".relative" do
    it "reaches a file next to the directory of the same name" do
      expect(described_class.relative("lib/aethor/presenters/guidance/trust.rb", "lib/aethor/presenters/guidance.rb"))
        .to eq("../guidance")
    end

    it "reaches a sibling" do
      expect(described_class.relative("lib/aethor/a/b.rb", "lib/aethor/a/c.rb")).to eq("c")
    end

    it "reaches a file deeper down" do
      expect(described_class.relative("lib/aethor/a.rb", "lib/aethor/a/b/c.rb")).to eq("a/b/c")
    end
  end

  describe ".resolve" do
    it "adds the extension and cleans the path" do
      expect(described_class.resolve("lib/aethor/a/b.rb", "../c")).to eq("lib/aethor/c.rb")
    end
  end

  describe ".constant" do
    it { expect(described_class.constant("lib/aethor/host/tool_catalog.rb")).to eq("Aethor::Host::ToolCatalog") }
  end
end
