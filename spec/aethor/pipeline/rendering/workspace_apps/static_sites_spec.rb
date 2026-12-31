# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/static_sites"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::StaticSites do
  let(:root) { Dir.mktmpdir("aethor-sites-root") }
  let(:site_dir) { Dir.mktmpdir("site-") }
  let(:merged) { { services: { redis: { image: "redis" } } } }
  let(:entries) { [static_site] }

  let(:context) do
    view = Aethor::Pipeline::Rendering::ComposeContext::ComposeView.new(
      workspace_name: "sample",
      platform_name: "platform",
      profile_name: "default",
      modules: %w[redis traefik],
      network_domain: "sample.localhost",
      credentials: nil,
      static_hosting:,
    )
    Struct.new(:view).new(view)
  end

  # The static hosting adapter the view names; a group overrides it.
  def static_hosting = "nginx"

  def static_site(**attributes)
    Aethor::Extensions::StaticSite.new(**{ name: "docs", subdomain: "docs", directory: site_dir }.merge(attributes))
  end

  def provider
    sites = entries
    Class.new { define_method(:entries) { |product_root:| product_root && sites } }.new
  end

  def rendered
    described_class.apply(merged, context)
  end

  def site
    merged.dig(:services, :aethor_site_docs)
  end

  before do
    Aethor::Extensions.register("sites") { |extension| extension.static_sites(provider) }
  end

  around do |example|
    CommunitySpecHelpers::ExtensionsReset.new.call do
      FileUtils.cp_r(Aethor::Pipeline::Pack::Initializer.example_root, Aethor::Pipeline::Pack::Paths.pack_dir(root))
      CommunitySpecHelpers::EnvScope.new.with("AETHOR_ALLOW_TEMP_PRODUCT_ROOT" => "1") do
        Aethor::Pipeline::ProductRoot.with_explicit(root) { example.run }
      end
    end
  ensure
    FileUtils.remove_entry(root)
    FileUtils.remove_entry(site_dir)
  end

  describe ".apply" do
    it "adds one service for a site whose directory exists" do
      rendered
      expect(merged[:services].keys).to eq(%i[redis aethor_site_docs])
    end

    it "serves the directory read-only" do
      rendered
      expect(site[:volumes]).to eq(["#{site_dir}:/usr/share/nginx/html:ro"])
    end

    it "routes the subdomain of the network domain to the web server" do
      rendered
      route = site[Aethor::Pipeline::Networking::IngressWiring::ROUTE_KEY]
      expect(route).to eq(host: "docs.sample.localhost", port: 80)
    end

    it "joins the network of the stack" do
      rendered
      expect(site[:networks]).to eq([Aethor::Pipeline::Rendering::Schema::NETWORK_KEY])
    end

    context "when the directory does not exist" do
      let(:entries) { [static_site(directory: "/no/such/dir")] }

      it "leaves the site out" do
        rendered
        expect(merged[:services].keys).to eq(%i[redis])
      end
    end

    context "when no provider is registered" do
      before do
        Aethor::Extensions.reset!
      end

      it "leaves the document as it was" do
        expect { rendered }.not_to(change { merged[:services].keys })
      end
    end

    context "with a hyphen in the name" do
      let(:entries) { [static_site(name: "api-docs")] }

      it "names the service with an underscore" do
        rendered
        expect(merged[:services]).to have_key(:aethor_site_api_docs)
      end
    end

    context "when two sites share a name" do
      let(:entries) { [static_site, static_site(subdomain: "other")] }

      it "refuses the render" do
        expect { rendered }.to raise_error(Aethor::Pipeline::Rendering::RenderError, /docs is declared more than once/)
      end
    end

    context "when two sites share a subdomain" do
      let(:entries) { [static_site, static_site(name: "api")] }

      it "names both sites" do
        expect { rendered }
          .to raise_error(Aethor::Pipeline::Rendering::RenderError, /docs and api both use the subdomain docs/)
      end
    end

    context "when the site is off" do
      let(:entries) { [static_site(enabled: false)] }

      it "leaves the site out, even with its directory there" do
        rendered
        expect(merged[:services].keys).to eq(%i[redis])
      end
    end

    context "when an off site shares a subdomain with a served one" do
      let(:entries) { [static_site, static_site(name: "api", enabled: false)] }

      it "still refuses the render" do
        expect { rendered }.to raise_error(Aethor::Pipeline::Rendering::RenderError, /both use the subdomain docs/)
      end
    end

    {
      "apps" => "the apps portal",
      "app" => "a workspace service",
      "traefik" => "a module of the stack",
    }.each do |subdomain, owner|
      context "when the subdomain is #{subdomain}" do
        let(:entries) { [static_site(subdomain:)] }

        it "refuses the render saying who owns it" do
          expect { rendered }.to raise_error(Aethor::Pipeline::Rendering::RenderError, /belongs to #{owner}/)
        end
      end
    end
  end

  describe ".apply, with another static hosting adapter" do
    def static_hosting = "caddy"

    def caddy
      Class.new do
        class << self
          def static_hosting_id = "caddy"

          def image = "caddy:alpine"

          def document_root = "/srv"

          def port = 8080
        end
      end
    end

    before do
      adapter = caddy
      Aethor::Extensions.register("caddy") { |extension| extension.adapters(:static_hosting, adapter) }
      rendered
    end

    it "takes the adapter's image" do
      expect(site[:image]).to eq("caddy:alpine")
    end

    it "mounts the site at the adapter's document root" do
      expect(site[:volumes]).to eq(["#{site_dir}:/srv:ro"])
    end

    it "routes the site to the adapter's port" do
      expect(site[Aethor::Pipeline::Networking::IngressWiring::ROUTE_KEY])
        .to eq(host: "docs.sample.localhost", port: 8080)
    end
  end

  describe ".apply, with a static hosting adapter that does not exist" do
    def static_hosting = "nope"

    it "refuses the render, naming it" do
      expect { rendered }.to raise_error(Aethor::Pipeline::Rendering::RenderError, /network.static_hosting nope/)
    end
  end

  describe ".hosting" do
    it "finds nginx by its id" do
      expect(described_class.hosting("nginx")).to eq(Aethor::Adapters::Capabilities::StaticHosting::Nginx)
    end
  end

  describe ".placements" do
    let(:entries) do
      [
        static_site,
        static_site(name: "api", subdomain: "api", directory: "/no/such/dir"),
        static_site(name: "blog", subdomain: "blog", enabled: false),
      ]
    end

    it "gives every site with its state, in the order of the providers" do
      expect(described_class.placements(context).map(&:state)).to eq(%i[served not_built off])
    end

    it "gives the URL each one has when served" do
      expect(described_class.placements(context).map(&:url))
        .to eq(%w[https://docs.sample.localhost https://api.sample.localhost https://blog.sample.localhost])
    end
  end

  describe described_class::Placement do
    def placement(**details)
      site = Aethor::Extensions::StaticSite.new(name: "docs", subdomain: "docs", directory: site_dir, **details)
      described_class.new(site:, host: "docs.sample.localhost")
    end

    it "says nothing more of a served site" do
      expect(placement.status_text).to be_nil
    end

    it "says the state of a site that is not served" do
      expect(placement(enabled: false).status_text).to eq("off")
    end

    it "adds the hint of the extension" do
      expect(placement(enabled: false, hints: { off: "turn it on" }).status_text).to eq("off: turn it on")
    end

    it "names the Compose service that serves it" do
      expect(placement.service).to eq("aethor_site_docs")
    end

    it "has no chip text for a served site" do
      expect(placement.chip_text).to be_nil
    end

    it "points the chip to doctor when the extension gave a hint" do
      expect(placement(enabled: false, hints: { off: "turn it on" }).chip_text).to eq("aethor doctor")
    end

    it "offers aethor doctor to copy when the extension gave a hint" do
      expect(placement(enabled: false, hints: { off: "turn it on" }).chip_command).to eq("aethor doctor")
    end

    it "offers nothing to copy without a hint" do
      expect(placement(enabled: false).chip_command).to be_nil
    end

    it "offers nothing to copy for a served site, even with a hint" do
      expect(placement(hints: { off: "turn it on" }).chip_command).to be_nil
    end

    it "gives the chip the state alone without a hint" do
      expect(placement(enabled: false).chip_text).to eq("off")
    end
  end

  describe ".services" do
    let(:entries) do
      [
        static_site(name: "api-docs", subdomain: "api"),
        static_site(name: "blog", subdomain: "blog", directory: "/no/such/dir"),
        static_site(name: "wiki", subdomain: "wiki", enabled: false),
      ]
    end

    it "lists the services of the sites that are served" do
      expect(described_class.services).to eq(["aethor_site_api_docs"])
    end
  end

  describe ".listing" do
    it "gives the sites for a network domain, without a render" do
      expect(described_class.listing(domain: "shop.localhost").map(&:host)).to eq(["docs.shop.localhost"])
    end
  end
end
