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
    )
    Struct.new(:view).new(view)
  end

  def static_site(name: "docs", subdomain: "docs", directory: site_dir)
    Aethor::Extensions::StaticSite.new(name:, subdomain:, directory:)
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

  before do
    Aethor::Extensions.register("sites") { |extension| extension.static_sites(provider) }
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
end
