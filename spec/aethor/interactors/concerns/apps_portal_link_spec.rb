# frozen_string_literal: true

require "aethor/interactors/concerns/apps_portal_link"

RSpec.describe Aethor::Interactors::Concerns::AppsPortalLink do
  let(:apps) { Aethor::Pipeline::Rendering::WorkspaceApps::AppsPortal }
  let(:modules) { [Aethor::Adapters::Registry.default_adapter(:ingress).module_name] }
  let(:resolved) { instance_double(Aethor::Pipeline::Resolution::ResolvedDefinition, modules:) }

  let(:command) do
    Class.new do
      include Aethor::Interactors::Concerns::AppsPortalLink

      attr_reader :lines

      def say_status(status, message, color) = (@lines ||= []) << [status, message, color]

      def announce = announce_apps_portal
    end.new
  end

  before do
    allow(apps).to receive_messages(enabled?: true, url: "https://apps.acme.localhost")
    allow(Aethor::Pipeline::Resolution::Engine).to receive(:resolve_defaults).and_return(resolved)
  end

  describe "#announce_apps_portal" do
    it "prints the URL of the apps portal as a portal line" do
      command.announce
      expect(command.lines).to eq([[:portal, "https://apps.acme.localhost", :cyan]])
    end

    context "with static sites" do
      let(:sites) do
        place = Aethor::Pipeline::Rendering::WorkspaceApps::StaticSites::Placement
        [
          Aethor::Extensions::StaticSite.new(
            name: "docs",
            subdomain: "docs",
            directory: Dir.mktmpdir("site-"),
          ),
          Aethor::Extensions::StaticSite.new(
            name: "blog",
            subdomain: "blog",
            directory: "/no/such/dir",
            hints: { not_built: "build it" },
          ),
        ].map { |site| place.new(site:, host: "#{site.name}.acme.localhost") }
      end

      def lines
        [
          [:portal, "https://apps.acme.localhost", :cyan],
          ["docs", "https://docs.acme.localhost", :cyan],
          ["blog", "not built: build it", :yellow],
        ]
      end

      before do
        allow(described_class::Portal).to receive(:sites).and_return(sites)
      end

      after do
        FileUtils.remove_entry(sites.first.site.directory)
      end

      it "prints one line per site under the portal: the URL of a served one, the step of the others" do
        command.announce
        expect(command.lines).to eq(lines)
      end
    end

    it "says nothing when the workspace has no services" do
      allow(apps).to receive(:enabled?).and_return(false)
      command.announce
      expect(command.lines).to be_nil
    end
  end

  describe Aethor::Interactors::Concerns::AppsPortalLink::Portal do
    it "has no static site when no extension offers one" do
      expect(described_class.sites).to eq([])
    end

    context "when an extension serves the portal" do
      before do
        allow(apps).to receive(:default_domain).and_return("acme.localhost")
        allow(Aethor::Extensions).to receive(:portal_url).and_yield.and_return("https://console.acme.localhost")
      end

      it "is the URL the extension gives, even without the ingress module" do
        allow(Aethor::Pipeline::Resolution::Engine)
          .to receive(:resolve_defaults)
          .and_return(instance_double(Aethor::Pipeline::Resolution::ResolvedDefinition, modules: []))
        expect(described_class.url).to eq("https://console.acme.localhost")
      end
    end

    it "is nil without the ingress module" do
      allow(Aethor::Pipeline::Resolution::Engine)
        .to receive(:resolve_defaults)
        .and_return(instance_double(Aethor::Pipeline::Resolution::ResolvedDefinition, modules: []))
      expect(described_class.url).to be_nil
    end

    it "is nil when the workspace does not resolve" do
      allow(Aethor::Pipeline::Resolution::Engine)
        .to receive(:resolve_defaults)
        .and_raise(Aethor::Pipeline::Resolution::ResolutionError, "no profile")
      expect(described_class.url).to be_nil
    end
  end
end
