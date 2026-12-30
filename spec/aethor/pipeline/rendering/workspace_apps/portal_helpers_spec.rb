# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_helpers"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalHelpers do
  describe described_class::Capability do
    subject(:subject_capability) { PortalNodes.capability("x", :link) }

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
        expect(PortalNodes.capability("x", state).card_partial).to eq(partial)
      end
    end

    it "has no graph card for a capability that does not run" do
      expect { PortalNodes.capability("x", :inactive).card_partial }.to raise_error(KeyError)
    end

    it "names the id of its flyout" do
      expect(PortalNodes.capability("postgres", :copy).flyout_id).to eq("flyout-postgres")
    end

    it "opens a graph flyout only when it has connection details" do
      expect(%i[link copy active inactive].map { |state| PortalNodes.capability("x", state).detailed? })
        .to eq([false, true, false, false])
    end

    it "is not a service" do
      expect(subject_capability.service?).to be(false)
    end

    it "lights its led when it runs" do
      expect(%i[link copy active].map { |state| PortalNodes.capability("x", state).led_state }).to all(eq("running"))
    end

    it "leaves its led out when it is only available" do
      expect(PortalNodes.capability("x", :inactive).led_state).to eq("available")
    end

    it "is named by its capability" do
      expect(PortalNodes.capability("redis", :active).title).to eq("Redis")
    end

    it "is made with its adapter" do
      expect(PortalNodes.capability("redis", :active).who).to eq("Adapter of redis")
    end

    it "is drawn with the logo of its adapter" do
      expect(PortalNodes.capability("redis", :active).tile).to eq("<svg>redis</svg>")
    end

    it "says its description on the second line of its chip" do
      expect(PortalNodes.capability("redis", :active).line).to eq("About redis")
    end

    it "says its address on that line when it has no description" do
      expect(PortalNodes.capability("traefik", :link, url: "https://traefik.localhost", description: "").line)
        .to eq("traefik.localhost")
    end

    it "knows that the line is its address only when it has no description" do
      expect(PortalNodes.capability("traefik", :link, url: "https://t.localhost", description: "").address_line?)
        .to be(true)
    end

    it "knows that a description is not an address" do
      expect(PortalNodes.capability("traefik", :link, url: "https://t.localhost").address_line?).to be(false)
    end

    it "has no address to open when it is not reached by one" do
      expect(PortalNodes.capability("postgres", :copy).url).to be_nil
    end

    it "lists the address first in its connection, then its fields" do
      expect(PortalNodes.capability("traefik", :link, url: "https://t.localhost").connection("Address").map(&:label))
        .to eq(%w[Address])
    end

    it "lists only its fields in its connection when it has no address" do
      expect(PortalNodes.capability("postgres", :copy).connection("Address").map(&:value)).to eq(%w[postgres.localhost])
    end

    it "lists nothing in its connection when it has neither" do
      expect(PortalNodes.capability("redis", :inactive).connection("Address")).to be_empty
    end
  end

  describe described_class::Application do
    it "names the id of its flyout after its key" do
      expect(PortalNodes.application("cart").flyout_id).to eq("flyout-app-cart")
    end

    it "is a service" do
      expect(PortalNodes.application("cart").service?).to be(true)
    end

    it "lights its led" do
      expect(PortalNodes.application("cart").led_state).to eq("running")
    end

    it "is named by its name" do
      expect(PortalNodes.application("cart").title).to eq("Cart")
    end

    it "is drawn with the icon of its language" do
      expect(PortalNodes.application("cart").tile).to include("<svg", 'aria-hidden="true"')
    end

    it "says its language and its version" do
      pinned = { name: "Ruby", version: "4.0", icon: "lang-ruby" }
      expect(PortalNodes.application("cart", language: pinned).who).to eq("Ruby <small>4.0</small>")
    end

    it "says only its language when its checkout pins no version" do
      expect(PortalNodes.application("cart").who).to eq("Ruby")
    end

    it "says its description on the second line of its chip" do
      expect(PortalNodes.application("cart").line).to eq("About cart")
    end

    it "says its address on that line when it has no description" do
      expect(PortalNodes.application("cart", description: "").line).to eq("cart.localhost")
    end

    it "lists its address as the only field of its connection" do
      expect(PortalNodes.application("cart").connection("Address").map(&:value)).to eq(%w[https://cart.localhost])
    end
  end

  describe described_class::Helpers do
    subject(:helpers) do
      described_class.new(
        [PortalNodes.application_view("cart")],
        [PortalNodes.capability_view("traefik", :link), PortalNodes.capability_view("postgres", :copy)],
        [PortalNodes.capability_view("redis", :inactive)],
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

    it "draws every node of the sidebar with the same chip" do
      expect(helpers.sections(titles).map { |section| [section.partial, section.local] })
        .to eq([["chip", :node], ["chip", :node], ["chip", :node]])
    end

    it "puts the static sites above the microservices, with their own chip" do
      with_sites = described_class.new([PortalNodes.application_view("cart")], [], [], sites: [{ name: "Docs" }])
      sections = with_sites.sections(titles.merge(sites: ["Sites", "1 active"]))
      expect(sections.map { |section| [section.title, section.partial] })
        .to eq([%w[Sites site_chip], %w[Microservices chip]])
    end

    it "leaves out a section with nothing to list" do
      only_running = described_class.new([], [PortalNodes.capability_view("traefik", :link)], [])
      expect(only_running.sections(titles).map(&:count)).to eq(["2 active"])
    end

    it "gives the capabilities that run" do
      expect(helpers.running.map(&:state)).to eq(%i[link copy])
    end

    it "gives every node a flyout, the microservices first, then the capabilities that run and the available ones" do
      expect(helpers.nodes.map(&:flyout_id)).to eq(%w[flyout-app-cart flyout-traefik flyout-postgres flyout-redis])
    end
  end
end
