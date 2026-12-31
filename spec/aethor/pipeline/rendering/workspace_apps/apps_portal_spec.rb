# frozen_string_literal: true

require "digest"
require "fileutils"
require "aethor/pipeline/rendering/workspace_apps/apps_portal"
require "aethor/pipeline/rendering/workspace_apps/static_sites"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::AppsPortal do
  describe "the page templates" do
    let(:templates) { Aethor::Pipeline::Rendering::WorkspaceApps::Schema::Templates }
    let(:partials) { Dir.children(templates::PARTIALS_DIR).map { |file| file[/\A_(.+)\.html\.erb\z/, 1] } }
    let(:named) { sources.scan(/render\.(?:call|collection)\("([a-z_]+)"/).flatten }

    # Partials picked by name at render time: the card of a capability and the icon of a layout preset.
    let(:rendered) do
      workspace_apps = Aethor::Pipeline::Rendering::WorkspaceApps
      (
        named +
          workspace_apps::PortalHelpers::Capability::CARD_PARTIALS.values +
          workspace_apps::PortalHelpers::SECTIONS.map(&:partial) +
          workspace_apps::PortalLayouts.all.map(&:icon_partial)
      ).uniq
    end

    let(:sources) do
      [templates::PORTAL_HTML_TEMPLATE, *Dir[File.join(templates::PARTIALS_DIR, "*")]]
        .map { |path| File.read(path) }
        .join
    end

    it "names every partial as _name.html.erb" do
      expect(partials).to all(be_a(String))
    end

    it "renders only partials that exist" do
      expect(rendered - partials).to be_empty
    end

    it "links the style sheets of the components of aethor-design-system" do
      expect(templates.stylesheets.drop(1)).to eq(AethorDesign::Components.styles)
    end

    it "loads the scripts of the head from aethor-design-system" do
      expect(Aethor::Pipeline::Rendering::WorkspaceApps::Schema::Scripts::HEAD)
        .to eq(AethorDesign::Components.head_scripts)
    end

    it "loads the parts of the graph before the graph" do
      expect(Aethor::Pipeline::Rendering::WorkspaceApps::Schema::Scripts::GRAPH.last)
        .to eq("components/scripts/architecture.js")
    end

    it "keeps no partial that nothing renders" do
      expect(partials - rendered).to be_empty
    end

    it "keeps no copy of a file of the Aethor identity: they come from aethor-design-system" do
      digest = ->(path) { Digest::SHA256.file(path).hexdigest }
      own = Dir.glob(File.join(templates::TEMPLATES_DIR, "**", "*")).select { |path| File.file?(path) }.map(&digest)
      expect(own & AethorDesign.files.map { |name| digest.call(AethorDesign.path(name)) }).to be_empty
    end

    it "takes each file of the portal from aethor-design-system, at the path it has there" do
      portal = Aethor::Pipeline::Rendering::WorkspaceApps::Schema::Portal
      expect(portal::PORTAL_ASSETS).to all(satisfy { |source, name| source == AethorDesign.path(name) })
    end

    it "links the variables of the identity before the styles of the components" do
      expect(templates.stylesheets.first).to eq("css/tokens.css")
    end
  end

  describe described_class::Page::Renderer do
    let(:renderer) { described_class.new(close_label: "Close", open_in_new_tab_label: "Open") }

    let(:apps) do
      [
        {
          key: "app:a",
          host: "a.localhost",
          display_host: "a.localhost",
          name: "A",
          description: "First",
          role: "services",
        },
        {
          key: "app:b",
          host: "b.localhost",
          display_host: "b.localhost",
          name: "B",
          description: "Second",
          role: "services",
        },
      ]
    end

    it "renders a partial with the locals of the page" do
      expect(renderer.call("close_button")).to include('aria-label="Close"')
    end

    it "gives a partial the locals it is given besides" do
      expect(renderer.call("app_card", app: apps.first)).to include('data-node="app:a"', ">First<")
    end

    it "renders a partial for each item, one after the other" do
      expect(renderer.collection("app_card", apps, as: :app).scan("class=\"card\"").size).to eq(2)
    end

    it "keeps the order of the items" do
      expect(renderer.collection("app_card", apps, as: :app)).to match(/app:a.*app:b/m)
    end

    it "renders nothing for no item" do
      expect(renderer.collection("app_card", [], as: :app)).to eq("")
    end

    it "lets a template render its partials with +render+" do
      templates = Aethor::Pipeline::Rendering::WorkspaceApps::Schema::Templates
      partial = File.join(templates::PARTIALS_DIR, "_close_button.html.erb")
      expect(renderer.render(partial)).to include("flyout-close")
    end
  end

  describe ".model" do
    it "has nothing to list for a workspace with no apps" do
      allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:entries).and_return([])
      expect(described_class.model(product_root: Dir.tmpdir)).to be_nil
    end
  end

  describe described_class::Page do
    let(:workspace_apps) { Aethor::Pipeline::Rendering::WorkspaceApps }
    let(:model) { page.model }

    let(:entries) do
      [
        instance_double(
          Aethor::Config::Entries::Repository,
          name: "cart",
          absolute_path: "/workspace/cart",
          present?: true,
          presentation: Aethor::Config::Entries::Repository::Presentation.new(
            display_name: "Cart <API>",
            description: "Cart service of the workspace."
          ),
        )
      ]
    end

    let(:page) do
      described_class.new(
        listing: described_class::Listing.new(entries:, graph: workspace_apps::PortalArchitecture::EMPTY),
        modules: %w[traefik postgres],
        project_name: "acme",
        site: workspace_apps::PortalCapabilities::Site.new(domain: "acme.localhost", credentials: nil),
      )
    end

    it "names the version of the shape of its model" do
      expect(model.schema_version).to eq(workspace_apps::PortalModel::SCHEMA_VERSION)
    end

    it "escapes the name of an app" do
      expect(model.applications.first.fetch(:name)).to eq("Cart &lt;API&gt;")
    end

    it "gives the host of an app under the domain of the workspace" do
      expect(model.applications.first.fetch(:host)).to eq("cart.acme.localhost")
    end

    it "gives the graph as parsed data" do
      expect(model.graph).to include("nodes" => [], "edges" => [], "layouts" => an_instance_of(Array))
    end

    it "gives one layout choice for each preset, the first pressed" do
      expect(model.layout_choices.map { |choice| choice.fetch(:pressed) }).to eq([true, false, false])
    end

    it "splits the capabilities by whether an adapter is active" do
      expect(model.running + model.available).to match_array(model.capabilities)
    end

    it "renders the page from its model" do
      expect(page.to_html).to eq(described_class.html(model))
    end

    it "offers the theme switch in the header" do
      expect(model.header).to eq(actions: [{ id: "theme", label: "Dark mode" }])
    end

    it "says an app is a service, with the icon of its language" do
      expect(model.applications.first).to include(kind: "service", icon: "lang-ruby")
    end

    it "gives an app the address it opens" do
      expect(model.applications.first.fetch(:url)).to eq("https://cart.acme.localhost")
    end

    it "gives an app what its health check asks" do
      expect(model.applications.first.fetch(:check)).to eq("GET /up")
    end

    it "lists the port and the health check of an app as its details" do
      expect(model.applications.first.fetch(:details)).to eq([%w[Port 3000], ["Health check", "GET /up"]])
    end

    it "gives a capability the kind and the icon of its capability" do
      postgres = model.capabilities.find { |card| card.fetch(:id) == "postgres" }
      expect(postgres).to include(kind: "database", icon: "database")
    end

    it "gives a capability that opens its address as its url" do
      expect(model.capabilities.find { |card| card.fetch(:id) == "traefik" }.fetch(:url))
        .to eq("https://traefik.acme.localhost")
    end

    it "gives a capability what its health check asks" do
      expect(model.capabilities.find { |card| card.fetch(:id) == "postgres" }.fetch(:check)).to eq("pg_isready")
    end

    it "links the logo of the identity from the components' directory" do
      expect(page.to_html).to include('src="logo/aethor-logo.svg"')
    end
  end

  describe "SERVICE_KEY" do
    it "uses the stable lowercase compose service key" do
      expect(described_class::SERVICE_KEY).to eq(:aethor_apps)
    end
  end

  describe ".apply" do
    let(:output_dir) { Pathname(Dir.mktmpdir("aethor-portal-")) }
    let(:merged) { { services: {} } }

    let(:context) do
      instance_double(
        Aethor::Pipeline::Rendering::ComposeContext,
        output_path: output_dir.join("platform.compose.yml"),
        view: view,
      )
    end

    let(:view) do
      Aethor::Pipeline::Rendering::ComposeContext::ComposeView.new(
        workspace_name: "acme",
        platform_name: "local",
        profile_name: "minimal",
        modules: %w[traefik postgres],
        network_domain: "acme.localhost",
        credentials: nil,
      )
    end

    before do
      allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:entries).and_return(entries)
    end

    after do
      FileUtils.remove_entry(output_dir) if output_dir.exist?
    end

    context "when workspace repositories are configured" do
      let(:entries) do
        [
          instance_double(
            Aethor::Config::Entries::Repository,
            name: "cart",
            absolute_path: "/workspace/cart",
            present?: true,
            presentation: Aethor::Config::Entries::Repository::Presentation.new(
              display_name: "Cart API",
              description: "Cart service of the workspace."
            ),
          )
        ]
      end

      def assets
        %w[
          css/tokens.css
          components/styles/tokens.css
          components/styles/graph.css
          components/scripts/theme.js
          logo/aethor-logo.svg
          fonts/exo-2-latin-400.woff2
          fonts/exo-2-latin-600.woff2
          fonts/OFL-Exo2.txt
        ]
      end

      def portal_file(name)
        output_dir.join("apps-portal", name)
      end

      # The sidebar, and the rest of the page.
      def page_parts
        before, sidebar, after = portal_file("index.html").read.partition(%r{<aside class="sidebar".*?</aside>}m)
        [before + after, sidebar]
      end

      before do
        described_class.apply(merged, context)
      end

      it "registers the portal under the stable service key" do
        expect(merged[:services].keys).to eq([:aethor_apps])
      end

      it "uses nginx for the portal service" do
        expect(merged[:services][:aethor_apps][:image]).to eq("nginx:alpine")
      end

      it "restarts unless stopped" do
        expect(merged[:services][:aethor_apps][:restart]).to eq("unless-stopped")
      end

      it "declares the portal route for the ingress" do
        expect(merged[:services][:aethor_apps][Aethor::Pipeline::Networking::IngressWiring::ROUTE_KEY])
          .to eq(host: "apps.acme.localhost", port: 80)
      end

      it "links the style sheets of the components in the order they are listed" do
        links = portal_file("index.html").read.scan(%r{<link rel="stylesheet" href="([^"]+)">}).flatten
        expect(links).to eq(Aethor::Pipeline::Rendering::WorkspaceApps::Schema::Templates.stylesheets)
      end

      it "loads the scripts of the page in the head and those of the graph at its end, in the order listed" do
        scripts = Aethor::Pipeline::Rendering::WorkspaceApps::Schema::Scripts
        head, body = portal_file("index.html").read.split("</head>")
        expect([head, body].map { |part| part.scan(/<script src="([^"]+)">/).flatten })
          .to eq([scripts::HEAD, scripts::GRAPH])
      end

      it "copies the files of the portal next to the page" do
        expect(assets.reject { |name| portal_file(name).file? }).to be_empty
      end

      it "links each app by its name and host" do
        expect(portal_file("index.html").read)
          .to include('href="https://cart.acme.localhost"', '<h3 class="card-name">Cart API</h3>')
      end

      it "opens each microservice in a new tab" do
        expect(portal_file("index.html").read)
          .to match(%r{<a class="card-link"\s+href="https://cart.acme.localhost"\s+target="_blank"})
      end

      it "shows the microservice name in capitals and its description" do
        expect(portal_file("index.html").read)
          .to include('<h3 class="card-name">Cart API</h3>', "Cart service of the workspace.")
      end

      it "has no title over the graph" do
        expect(portal_file("index.html").read).not_to include(">Architecture</h2>")
      end

      it "lists in the sidebar the microservices, then the capabilities that run, then the available ones" do
        sections = page_parts.last.scan(%r{group-title">\s*(\w+)\s*<span class="count">([^<]+)</span>})
        expect(sections)
          .to eq([["Microservices", "1 active"], ["Capabilities", "2 active"], ["Capabilities", "10 available"]])
      end

      it "opens the flyout of each microservice from its chip" do
        expect(page_parts.last).to include('data-flyout="flyout-app-cart"', 'aria-controls="flyout-app-cart"')
      end

      it "offers each microservice's address on its chip, to open in a new tab" do
        expect(page_parts.last)
          .to match(%r{<a class="act"\s+href="https://cart.acme.localhost"\s+target="_blank"\s+rel="noopener})
      end

      it "draws the chip of a microservice with the icon of its kind and its description as the line" do
        expect(page_parts.last).to include(
          '<span class="chip-kind" aria-hidden="true"><svg',
          '<span class="chip-line">Cart service of the workspace.</span>',
        )
      end

      it "puts the sidebar beside the graph, with a button that folds it" do
        expect(portal_file("index.html").read)
          .to match(%r{<div class="workspace" id="workspace">\s*<aside class="sidebar".*data-sidebar-toggle}m)
      end

      it "gives the graph frame zoom controls" do
        expect(portal_file("index.html").read).to include('data-zoom="in"', 'data-zoom="out"', 'data-zoom="fit"')
      end

      it "links an active routed capability without showing its URL" do
        expect(portal_file("index.html").read)
          .to match(%r{<a class="cap-body"\s+href="https://traefik.acme.localhost"})
      end

      it "gives the microservice, each active capability card and each of the 13 flyouts a description" do
        expect(portal_file("index.html").read.scan("class=\"cap-description\"").size).to eq(16)
      end

      it "gives the microservice and each of the 12 capabilities a led in the sidebar" do
        expect(portal_file("index.html").read.scan('<span class="chip-led" aria-hidden="true"></span>').size)
          .to eq(13)
      end

      it "lights the led of each chip in the colour of its role" do
        expect(page_parts.last)
          .to include('<li data-role="services">', '<li data-role="data">', '<li data-role="edge">')
      end

      it "names the adapter of a capability in its flyout, beside its logo" do
        expect(portal_file("index.html").read).to include('<p class="fly-meta">PostgreSQL</p>')
      end

      it "gives the microservice and each of the 12 capabilities a line of one row in the sidebar" do
        expect(page_parts.last.scan('<span class="chip-line').size).to eq(13)
      end

      it "shows the whole description of a capability in its flyout" do
        expect(portal_file("index.html").read)
          .to include('<p class="cap-description">Routes HTTPS traffic from each hostname to its service.</p>')
      end

      it "shows each Postgres connection setting as its own copyable field" do
        expect(portal_file("index.html").read)
          .to include('data-copy="postgres.acme.localhost"', 'data-copy="5433"', 'data-copy="postgres"')
      end

      it "puts only the active capabilities in the graph" do
        graph = portal_file("index.html").read[%r{<main class="portal">.*?</main>}m]
        expect([graph.include?("Traefik"), graph.include?("Grafana")]).to eq([true, false])
      end

      it "lists the available capabilities in the sidebar, with their adapter in their flyout" do
        expect(portal_file("index.html").read).to include('id="flyout-grafana"', '<p class="fly-meta">Grafana</p>')
      end

      it "lists every microservice and capability in the sidebar, the active ones apart from the available ones" do
        sidebar = page_parts.last
        expect([sidebar.scan('data-state="running"').size, sidebar.scan('class="chip chip-inactive"').size])
          .to eq([3, 10])
      end

      it "gives every node a flyout" do
        expect(portal_file("index.html").read.scan('<aside class="flyout"').size).to eq(13)
      end

      it "opens the Postgres connection details in a side flyout from its card" do
        expect(portal_file("index.html").read)
          .to include('data-flyout="flyout-postgres"', 'id="flyout-postgres"', 'role="dialog"')
      end

      it "describes every capability card with its adapter's summary" do
        expect(portal_file("index.html").read).to include("Routes HTTPS traffic from each hostname to its service.")
      end

      it "marks every card of the graph with the id its links use" do
        expect(portal_file("index.html").read)
          .to include('data-node="app:cart"', 'data-node="traefik"', 'data-node="postgres"')
      end

      it "draws the architecture graph from its data" do
        expect(portal_file("index.html").read)
          .to include('id="architecture-graph"', '"id":"app:cart"', 'src="components/scripts/architecture.js"')
      end

      it "gives the graph laid out with every preset, in order, each with a place for every card" do
        data = JSON.parse(portal_file("index.html").read[%r{id="architecture-data">(.*?)</script>}m, 1])
        ids = data.fetch("nodes").map { |node| node.fetch("id") }.sort
        expect(data.fetch("layouts").map { |layout| [layout.fetch("name"), layout.fetch("nodes").keys.sort] })
          .to eq([["layered", ids], ["lanes", ids], ["orthogonal", ids]])
      end

      it "lists the layout presets in one menu of the toolbar, the first one chosen" do
        menu = portal_file("index.html").read[%r{<div class="layout-menu">.*?</div>\s*</div>}m]
        expect(menu.scan(/data-layout="(\w+)"\s+aria-checked="(\w+)"/))
          .to eq([%w[layered true], %w[lanes false], %w[orthogonal false]])
      end

      it "opens the layout menu from a single button" do
        expect(portal_file("index.html").read)
          .to match(/data-layout-menu\s+aria-haspopup="menu"\s+aria-expanded="false"/)
      end

      it "colours each card of the graph by its role" do
        roles = %w[app:cart services postgres data traefik edge].each_slice(2).map do |node, role|
          %(data-node="#{node}" data-role="#{role}")
        end
        expect(portal_file("index.html").read).to include(*roles)
      end

      it "gives the graph a legend of the roles it shows, the kinds of link and the symbols" do
        legend = portal_file("index.html").read[%r{<aside class="legend".*?</aside>}m]
        expect(legend.scan(/data-role="(\w+)"/).flatten + legend.scan(/legend-line-(\w+)/).flatten)
          .to eq(%w[edge services data traffic uses requires])
      end

      it "lets the reader hide the legend" do
        expect(portal_file("index.html").read).to match(/data-zoom="legend"\s+aria-pressed="true"/)
      end

      it "switches the theme from the header" do
        expect(page_parts.first)
          .to match(/<header class="topbar">.*class="theme-toggle"\s+type="button"\s+role="switch"\s+data-theme/m)
      end

      it "keeps the theme switch out of the sidebar" do
        expect(page_parts.last).not_to include("theme-toggle")
      end

      it "links the crystal of the header to the Aethor Framework site, in a new tab" do
        expect(portal_file("index.html").read)
          .to match(%r{<a class="crystal"\s+href="https://aethorframework.org/"\s+target="_blank"})
      end

      it "signs the footer with a copyright whose year the page writes" do
        expect(portal_file("index.html").read).to match(
          %r{<footer class="portal-footer">\s*<small>\s*&copy; <span data-year></span> Aethor Framework\s*</small>}
        )
      end

      it "lets the reader hide the blueprint behind the graph" do
        expect(portal_file("index.html").read).to match(/data-zoom="blueprint"\s+aria-pressed="true"/)
      end

      it "draws a ruler on each side of the blueprint" do
        expect(portal_file("index.html").read.scan(/class="ruler ruler-(\w+)"/).flatten)
          .to eq(%w[top right bottom left])
      end

      it "tells each entry of the legend what it lights in the graph" do
        legend = portal_file("index.html").read[%r{<aside class="legend".*?</aside>}m]
        roles = %w[edge services data].map { |role| "[data-role=#{role}]" }
        expect(legend.scan(/data-legend-(?:cards|links)="([^"]+)"/).flatten)
          .to eq([*roles, "traffic", "uses", "requires", ":has(a[target=_blank])", ":has([data-flyout])"])
      end

      it "names the lane of each capability by what it provides" do
        data = JSON.parse(portal_file("index.html").read[%r{id="architecture-data">(.*?)</script>}m, 1])
        lanes = data.fetch("layouts").find { |layout| layout.fetch("name") == "lanes" }
        expect(lanes.fetch("bands").map { |band| band.fetch("label") }).to eq(%w[Edge Services Data])
      end

      it "copies the scripts next to the page" do
        scripts = Aethor::Pipeline::Rendering::WorkspaceApps::Schema::Scripts
        expect((scripts::HEAD + scripts::GRAPH).reject { |name| portal_file(name).file? })
          .to be_empty
      end

      it "grays out a capability that is not active" do
        expect(portal_file("index.html").read).to include('class="chip chip-inactive" data-state="available"')
      end

      it "lets a host wrap only before a dot" do
        expect(portal_file("index.html").read).to include("cart<wbr>.acme<wbr>.localhost")
      end

      it "loads no font or stylesheet from the network" do
        # Links the reader follows (the apps, the ingress, the Aethor site) are not loaded with the page.
        expect(portal_file("index.html").read)
          .not_to match(%r{(href|src)="https?://(?!cart\.|traefik\.|aethorframework\.org/")})
      end
    end

    context "when an extension serves the portal" do
      let(:entries) { [instance_double(Aethor::Config::Entries::Repository, name: "cart")] }

      it "renders no static portal" do
        allow(Aethor::Extensions).to receive(:portal_url).and_return("https://console.acme.localhost")
        described_class.apply(merged, context)
        expect(merged[:services]).to be_empty
      end
    end

    context "when no repositories are configured" do
      let(:entries) { [] }

      it "does not register an AppsPortal compose service" do
        described_class.apply(merged, context)
        expect(merged[:services]).to be_empty
      end
    end
  end

  describe ".apply with static sites" do
    let(:output_dir) { Pathname(Dir.mktmpdir("aethor-portal-")) }
    let(:site_dir) { Dir.mktmpdir("site-") }
    let(:hints) { { not_built: "build it", off: "turn it on" } }

    let(:context) do
      view = Aethor::Pipeline::Rendering::ComposeContext::ComposeView.new(
        workspace_name: "acme",
        platform_name: "local",
        profile_name: "minimal",
        modules: %w[traefik],
        network_domain: "acme.localhost",
        credentials: nil,
      )
      instance_double(Aethor::Pipeline::Rendering::ComposeContext, output_path: output_dir.join("x.yml"), view:)
    end

    let(:entries) do
      presentation = Aethor::Config::Entries::Repository::Presentation.new(display_name: "Cart", description: "Carts.")
      [
        instance_double(
          Aethor::Config::Entries::Repository,
          name: "cart",
          absolute_path: "/workspace/cart",
          present?: true,
          presentation:,
        ),
      ]
    end

    def placement(name, **details)
      attributes = { name:, subdomain: name, directory: site_dir, hints: }.merge(details)
      site = Aethor::Extensions::StaticSite.new(**attributes)
      Aethor::Pipeline::Rendering::WorkspaceApps::StaticSites::Placement.new(site:, host: "#{name}.acme.localhost")
    end

    def site_lifecycle(site)
      job = described_class::Job.new(merged: { services: {} }, context:, entries:, sites: [site])
      job.page.model.sites.first.fetch(:lifecycle)
    end

    def sidebar(sites)
      described_class.apply({ services: {} }, context, sites:)
      output_dir.join("apps-portal", "index.html").read[%r{<aside class="sidebar".*?</aside>}m]
    end

    before do
      allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:entries).and_return(entries)
    end

    after do
      FileUtils.remove_entry(output_dir)
      FileUtils.remove_entry(site_dir)
    end

    it "lists the static sites above the microservices" do
      html = sidebar([placement("docs", display_name: "Docs")])
      expect(html.index("Sites")).to be < html.index("Microservices")
    end

    it "links a served site, lit" do
      expect(sidebar([placement("docs", display_name: "Docs")]))
        .to include('class="chip"', 'data-state="running"', 'href="https://docs.acme.localhost"', ">Docs<")
    end

    it "shows the host of a served site on one line, as a microservice does" do
      expect(sidebar([placement("docs")])).to include('<span class="chip-line is-url">docs.acme.localhost</span>')
    end

    it "shows a site that is not built as inactive, pointing to doctor" do
      expect(sidebar([placement("docs", directory: "/no/such/dir")]))
        .to include('<button class="chip chip-inactive"', '<span class="chip-line"><code>aethor doctor</code></span>')
    end

    it "copies aethor doctor when clicked, leaving the step to the extension's doctor check" do
      expect(sidebar([placement("docs", directory: "/no/such/dir")]))
        .to include('data-copy="aethor doctor"', 'data-copied="Copied"', 'title="Copy aethor doctor, then run it')
    end

    it "keeps the extension's step out of the chip" do
      expect(sidebar([placement("docs", directory: "/no/such/dir")])).not_to include("build it")
    end

    it "shows a site that is off as inactive, pointing to doctor" do
      expect(sidebar([placement("docs", enabled: false)])).to include("<code>aethor doctor</code>")
    end

    it "gives a served site its Compose service in the model" do
      expect(site_lifecycle(placement("api-docs"))).to eq(service: "aethor_site_api_docs", unmanaged: nil)
    end

    it "says why a site that is not served has none" do
      expect(site_lifecycle(placement("docs", enabled: false))).to eq(service: nil, unmanaged: :off)
    end

    it "has no section of sites when no extension offers one" do
      expect(sidebar([])).not_to include(">Sites")
    end
  end
end
