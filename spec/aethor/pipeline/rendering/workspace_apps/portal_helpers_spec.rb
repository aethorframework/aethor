# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_helpers"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalHelpers do
  let(:view) do
    ->(id, state) do
      {
        id:,
        state:,
        description: "About #{id}",
        href: "https://#{id}.localhost",
        capability: id.capitalize,
      }
    end
  end

  let(:capability) do
    ->(id, state) { Aethor::Pipeline::Rendering::WorkspaceApps::PortalHelpers::Capability.new(view.call(id, state)) }
  end

  describe described_class::Capability do
    subject(:subject_capability) { capability.call("x", :link) }

    it "gives the fields of its card" do
      expect(subject_capability.fetch(:capability)).to eq("X")
    end

    it "raises on a field its card does not have" do
      expect { subject_capability.fetch(:missing) }.to raise_error(KeyError)
    end

    {
      link: "capability_card_link",
      copy: "capability_card_copy",
      active: "capability_card_active",
    }.each do |state, partial|
      it "draws the graph card of a #{state} capability with #{partial}" do
        expect(capability.call("x", state).card_partial).to eq(partial)
      end
    end

    it "has no graph card for a capability that does not run" do
      expect { capability.call("x", :inactive).card_partial }.to raise_error(KeyError)
    end

    it "names the id of its flyout" do
      expect(capability.call("postgres", :copy).flyout_id).to eq("flyout-postgres")
    end

    it "opens a flyout only when it has connection details" do
      expect(%i[link copy active inactive].map { |state| capability.call("x", state).detailed? })
        .to eq([false, true, false, false])
    end

    it "writes the chip of a capability that links as a link that opens in a new tab" do
      expect(capability.call("traefik", :link).chip.opening).to eq(
        '<a class="chip chip-active" href="https://traefik.localhost" target="_blank" ' \
          'rel="noopener noreferrer" title="About traefik">',
      )
    end

    it "writes the chip of a capability with details as a button for its flyout" do
      expect(capability.call("postgres", :copy).chip.opening).to eq(
        '<button class="chip chip-active" type="button" data-flyout="flyout-postgres" aria-haspopup="dialog" ' \
          'aria-controls="flyout-postgres" title="About postgres">',
      )
    end

    it "writes the chip of a capability with nothing to open as a plain element" do
      expect(capability.call("mkcert", :active).chip.opening)
        .to eq('<div class="chip chip-active" title="About mkcert">')
    end

    it "writes the chip of an available capability as disabled" do
      expect(capability.call("redis", :inactive).chip.opening)
        .to eq('<div class="chip chip-inactive" aria-disabled="true" title="About redis">')
    end

    it "closes the chip with the tag it opened" do
      expect(%i[link copy active inactive].map { |state| capability.call("x", state).chip.closing })
        .to eq(%w[</a> </button> </div> </div>])
    end
  end

  describe described_class::Helpers do
    subject(:helpers) do
      described_class.new(
        [{ key: "app:cart", name: "Cart" }],
        [view.call("traefik", :link), view.call("postgres", :copy)],
        [view.call("redis", :inactive)],
      )
    end

    let(:titles) do
      {
        apps: ["Microservices", "1 active"],
        running: ["Capabilities", "2 active"],
        available: ["Capabilities", "1 available"],
      }
    end

    it "lists the microservices, then the capabilities that run, then the available ones" do
      expect(helpers.sections(titles).map { |section| [section.title, section.count, section.items.size] })
        .to eq([["Microservices", "1 active", 1], ["Capabilities", "2 active", 2], ["Capabilities", "1 available", 1]])
    end

    it "draws the microservices with their own chip and the capabilities with theirs" do
      expect(helpers.sections(titles).map { |section| [section.partial, section.local] })
        .to eq([["app_chip", :app], ["chip", :cap], ["chip", :cap]])
    end

    it "puts the static sites above the microservices, with their own chip" do
      with_sites = described_class.new([{ key: "app:cart" }], [], [], sites: [{ name: "Docs" }])
      sections = with_sites.sections(titles.merge(sites: ["Sites", "1 active"]))
      expect(sections.map { |section| [section.title, section.partial] })
        .to eq([%w[Sites site_chip], %w[Microservices app_chip]])
    end

    it "leaves out a section with nothing to list" do
      only_running = described_class.new([], [view.call("traefik", :link)], [])
      expect(only_running.sections(titles).map(&:count)).to eq(["2 active"])
    end

    it "gives the capabilities that run" do
      expect(helpers.running.map(&:state)).to eq(%i[link copy])
    end

    it "gives the capabilities that open a flyout with their connection details" do
      expect(helpers.detailed.map { |item| item.fetch(:id) }).to eq(%w[postgres])
    end
  end
end
