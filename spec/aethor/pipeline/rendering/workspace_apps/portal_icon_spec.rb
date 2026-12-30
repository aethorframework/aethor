# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_icon"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalIcon do
  describe ".svg" do
    it "inlines an icon of aethor-design-system" do
      expect(described_class.svg("database")).to start_with("<svg").and end_with("</svg>")
    end

    it "hides the drawing from assistive technology, the label being the text beside it" do
      expect(described_class.svg("open")).to include('aria-hidden="true" focusable="false"')
    end

    it "takes the colour of its text" do
      expect(described_class.svg("bolt")).to include('stroke="currentColor"')
    end

    it "takes a symbol" do
      expect(described_class.svg(:bolt)).to eq(described_class.svg("bolt"))
    end

    it "draws the default icon for a key it does not know" do
      expect(described_class.svg("no-such-icon")).to eq(described_class.svg(AethorDesign::Components::Icons::DEFAULT))
    end

    it "never reads outside the icons of the design system" do
      expect(described_class.svg("../../css/tokens")).to eq(described_class.svg("cube"))
    end

    it "draws every icon of the design system" do
      drawings = AethorDesign::Components::Icons::KEYS.map { |key| described_class.svg(key) }
      expect(drawings.grep(/\A<svg /).size).to eq(AethorDesign::Components::Icons::KEYS.size)
    end
  end
end
