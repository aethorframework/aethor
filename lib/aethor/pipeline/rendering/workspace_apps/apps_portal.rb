# frozen_string_literal: true

require "cgi"
require "erb"
require "fileutils"
require "json"

require_relative "../compose_merger"
require_relative "../../networking/ingress_wiring"
require_relative "../../graph/builder"
require_relative "../../modules/binder"
require_relative "../../modules/registry"
require_relative "../../pack/workspace/parser"
require_relative "../../product_root"
require_relative "../compose_context"
require_relative "schema"
require_relative "portal_architecture"
require_relative "portal_capabilities"
require_relative "portal_helpers"
require_relative "portal_lanes"
require_relative "portal_layouts"
require_relative "portal_lifecycle"
require_relative "portal_logo"
require_relative "portal_model"
require_relative "portal_services"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # Static index page listing workspace apps (OrbStack-style local directory).
        class AppsPortal
          PORTAL_DIR = "apps-portal"
          PORTAL_HOST = "apps"
          SERVICE_KEY = :aethor_apps

          # What the portal says and lists, with no markup (see {PortalModel}).
          Model = PortalModel::Model

          # One portal build: the Compose document, its context, the workspace apps and the static sites.
          Job = Data.define(:merged, :context, :entries, :sites) do
            # @return [String]
            def domain = Domain.normalize(context.view.network_domain)

            # @return [Array<String>] active module names
            def modules = Array(context.view.modules).map(&:to_s)

            # @return [Page]
            def page
              view = context.view
              Page.new(
                listing: Page::Listing.new(entries:, graph: architecture, sites:),
                modules:,
                project_name: view.workspace_name,
                site: PortalCapabilities::Site.new(domain:, credentials: view.credentials),
              )
            end

            private

            # @return [PortalArchitecture::Graph]
            def architecture
              PortalArchitecture.build(
                PortalArchitecture::Source.new(
                  services: merged.fetch(:services, {}),
                  apps: entries,
                  modules:,
                  registry: Modules::Registry.load,
                ),
              )
            end
          end

          # The model of the portal of a workspace: the Compose document of its modules and apps, as the render
          # builds it, with no portal service and no file written.
          class ModelBuild
            # @param entries [Array] the repositories of the workspace
            def initialize(entries)
              @entries = entries
            end

            # @return [Model, nil] nil when no app has a service
            def call
              merged = Renderers::ModuleComposer.merged_document(context)
              sites = StaticSites.placements(context)
              return unless ComposeMerge.merge_apps(merged, context)

              Job.new(merged:, context:, entries: @entries, sites:).page.model
            end

            private

            # @return [ComposeContext] the context of the workspace the product root names
            def context
              @context ||= Pipeline::Rendering::ComposeContext.build(
                Modules::Binder.bind(graph: Graph::Builder.build_defaults, registry: Modules::Registry.load),
              )
            end
          end

          class << self
            # @param domain [String, nil] network domain; defaults to pack workspace domain
            # @return [String]
            def url(domain: default_domain)
              "https://#{PORTAL_HOST}.#{Domain.normalize(domain)}"
            end

            # @return [Boolean]
            def enabled?
              ::Aethor::Workspace::Repositories::RepositoryCatalog.entries.any?
            end

            # @return [String, nil]
            def default_domain
              name = Aethor::Pipeline::Pack::Workspace::Parser.load.metadata.name
              return if name.to_s.empty?

              "#{name}.localhost"
            end

            # @param merged [Hash]
            # @param context [ComposeContext]
            # @param sites [Array<StaticSites::Placement>] the static sites the extensions offer, in any state
            # @return [void]
            def apply(merged, context, sites: [])
              entries = repository_entries
              return if entries.empty? || Aethor::Extensions.portal_url { context.view.network_domain }

              install_portal(Job.new(merged:, context:, entries:, sites:))
            end

            # The data of the portal of a workspace, built without writing a file and whichever provider serves the
            # portal: what {apply} renders, for a page of another process to show.
            #
            # @param product_root [String, Pathname] the workspace
            # @return [Model, nil] nil when the workspace has no apps to list
            def model(product_root:)
              Pipeline::ProductRoot.with_explicit(product_root) do
                entries = repository_entries
                ModelBuild.new(entries).call unless entries.empty?
              end
            end

            private

            # @return [Array]
            def repository_entries
              ::Aethor::Workspace::Repositories::RepositoryCatalog.entries
            end

            # @param job [Job]
            # @return [void]
            def install_portal(job)
              context = job.context
              write_assets(job.page, context.output_path.dirname)
              hosting = StaticSites.hosting(context.view.static_hosting)
              merge_portal_service(job.merged, job.domain, hosting)
            end

            # @param merged [Hash]
            # @param domain [String]
            # @return [void]
            def merge_portal_service(merged, domain, hosting)
              Rendering::DocumentSectionMerger
                .merge!(merged, { services: { SERVICE_KEY => service(domain, hosting) } })
            end

            # @param page [Page]
            # @param output_dir [Pathname]
            # @return [void]
            def write_assets(page, output_dir)
              dir = output_dir.join(PORTAL_DIR)
              Schema::PORTAL_ASSETS.each { |src, name| copy_asset(src, dir.join(name)) }
              File.write(dir.join("index.html"), page.to_html)
            end

            # @param source [String]
            # @param target [Pathname]
            # @return [void]
            def copy_asset(source, target)
              FileUtils.mkdir_p(target.dirname)
              FileUtils.cp(source, target)
            end

            # The portal's page served by the static hosting adapter of the workspace.
            #
            # @param domain [String]
            # @param hosting [Class] the static hosting adapter
            # @return [Hash]
            def service(domain, hosting)
              {
                image: hosting.image,
                restart: Rendering::Schema::RESTART_POLICY,
                volumes: ["./#{PORTAL_DIR}:#{hosting.document_root}:ro"],
                networks: [Schema::NETWORK_KEY],
                **Networking::IngressWiring.route(host: "#{PORTAL_HOST}.#{domain}", port: hosting.port),
              }
            end
          end

          # Renders `templates/index.html.erb` with escaped portal locals.
          class Page
            SCOPE = "pipeline.rendering.workspace_apps.apps_portal"
            SERVICES_ROLE = PortalLanes.role(kind: :app)
            # Static sites are tools of the platform, not services: they take its colour.
            SITES_ROLE = "platform"

            # Escaped I18n strings for the portal HTML template.
            module Copy
              module_function

              # @param key [Symbol]
              # @param interpolations [Hash]
              # @return [String]
              def fetch(key, **interpolations)
                CGI.escapeHTML(I18n.t("#{SCOPE}.#{key}", **interpolations))
              end

              # Lets a long host wrap before a dot instead of inside a label.
              #
              # @param escaped_host [String] HTML-escaped host
              # @return [String]
              def breakable(escaped_host)
                escaped_host.gsub(".", "<wbr>.")
              end

              # @param capability [String]
              # @return [String] display name, or the capitalized id when none is declared
              def capability_name(capability)
                CGI.escapeHTML(I18n.t("#{SCOPE}.capability_names.#{capability}", default: capability.capitalize))
              end

              # @param module_name [String]
              # @return [String] the name of the tool, as its adapter writes it
              def tool_name(module_name)
                adapter = Aethor::Adapters::Registry.service(module_name)
                CGI.escapeHTML(adapter ? adapter.display_name : module_name.capitalize)
              end

              # @param lane [PortalLanes::Lane]
              # @return [Hash] its +name+ and escaped +label+
              def legend_role(lane) = { name: lane.name, label: escape(lane.label) }

              # @param text [String]
              # @return [String] HTML-escaped text
              def escape(text)
                CGI.escapeHTML(text.to_s)
              end

              # @return [Hash] the +actions+ of the header: the theme switch, which the page draws itself
              def header
                { actions: [{ id: "theme", label: fetch(:theme_toggle) }] }
              end

              # @return [Hash] the words of a flyout: the kind of a microservice, its buttons and its sections
              def flyout_labels
                %i[microservice open connection details address].to_h do |key|
                  [:"flyout_#{key}_label", fetch(:"flyout.#{key}")]
                end
              end

              # @return [Hash] the labels of the controls of the graph: zoom, fit, blueprint, layout menu and restore
              def zoom_labels
                {
                  zoom_label: fetch(:zoom),
                  zoom_in_label: fetch(:zoom_in),
                  zoom_out_label: fetch(:zoom_out),
                  zoom_fit_label: fetch(:zoom_fit),
                  blueprint_toggle_label: fetch(:blueprint_toggle),
                  layout_reset_label: fetch(:layout_reset),
                  layout_menu_label: fetch(:layout_menu),
                }
              end

              # @return [Array<Hash>] an entry of the layout menu for each preset, the first chosen
              def layout_choices
                PortalLayouts.all.each_with_index.map do |preset, index|
                  name = preset.name
                  {
                    name:,
                    label: fetch(:"layouts.#{name}.name"),
                    hint: fetch(:"layouts.#{name}.hint"),
                    pressed: index.zero?,
                  }
                end
              end

              # @return [Hash] the words of the legend of the graph
              def legend_labels
                labels =
                  %i[title toggle roles lines symbols open details]
                    .to_h { |key| [:"legend_#{key}_label", fetch(:"legend.#{key}")] }
                labels.merge(legend_links: PortalArchitecture::KINDS.map { |kind| [kind, fetch(:"legend.#{kind}")] })
              end

              # @param apps [Integer] microservices
              # @param running [Integer] capabilities that run
              # @param available [Integer] capabilities no active adapter provides
              # @return [Hash{Symbol => Array(String, String)}] title and count label of each section of the sidebar
              def section_titles(apps, running, available)
                capabilities = fetch(:capabilities)
                {
                  apps: [fetch(:applications), fetch(:"sidebar.active", count: apps)],
                  running: [capabilities, fetch(:"sidebar.active", count: running)],
                  available: [capabilities, fetch(:"sidebar.available", count: available)],
                }
              end

              # @param placement [StaticSites::Placement]
              # @return [Hash] the escaped fields of its chip; +status+ is nil when it is served, +command+ when the
              #   chip copies nothing
              def site_chip(placement)
                site = placement.site
                host = CGI.escapeHTML(placement.host)
                {
                  name: escape(site.display_name || site.name),
                  url: escape(placement.url),
                  lifecycle: PortalLifecycle.of_site(placement).to_h,
                  host:,
                  description: escape(site.description),
                  status: placement.chip_text&.then { |text| escape(text) },
                  **copy_fields(placement.chip_command),
                }
              end

              # @param command [String, nil] what the chip copies
              # @return [Hash] the escaped +command+ the chip copies and the words of its tooltip and its copied
              #   state; +command+ nil when the chip copies nothing
              def copy_fields(command)
                return { command: nil } unless command

                { command: escape(command), copy_title: fetch(:copy_doctor), copied: fetch(:copied) }
              end

              # @param served [Integer] static sites that are served
              # @return [Array(String, String)] title and count label of the section of the static sites
              def sites_title(served)
                [fetch(:sites), fetch(:"sidebar.active", count: served)]
              end

              # @return [Hash] the words of the sidebar
              def sidebar_labels
                { sidebar_title: fetch(:"sidebar.title"), sidebar_toggle_label: fetch(:"sidebar.toggle") }
              end
            end

            # Renders an ERB template with a set of locals. The template gets +render+ too:
            # +render.call("hero")+ renders +partials/_hero.html.erb+ with the same locals plus the
            # keywords it is given, and +render.collection("app_card", apps, as: :app)+ renders a partial
            # for each item, with the item under that name.
            class Renderer
              # @param locals [Hash]
              def initialize(locals)
                @locals = locals
              end

              # @param path [String] the template
              # @return [String]
              def render(path)
                ERB.new(File.read(path), trim_mode: "-").result_with_hash(@locals.merge(render: self))
              end

              # @param name [String] the partial, +"hero"+ for +_hero.html.erb+
              # @param extra [Hash] locals the partial sees besides the page's
              # @return [String]
              def call(name, **extra)
                self.class.new(@locals.merge(extra)).render(Schema::Templates.partial(name))
              end

              # @param name [String] the partial
              # @param items [Array]
              # @param as [Symbol] the local that holds the item in the partial
              # @return [String] the partial rendered for each item, one after the other
              def collection(name, items, as:) = items.map { |item| call(name, as => item) }.join
            end

            # What the page lists besides the capability cards: the workspace apps, the architecture graph and
            # the static sites the extensions offer (none unless an extension does).
            Listing = Data.define(:entries, :graph, :sites) do
              def initialize(entries:, graph:, sites: [])
                super
              end
            end

            # @param listing [Listing]
            # @param modules [Array<String>]
            # @param project_name [String] workspace metadata.name
            # @param site [PortalCapabilities::Site]
            def initialize(listing:, modules:, project_name:, site:)
              @listing = listing
              @site = site
              @modules = modules.map(&:to_s)
              @project_name = project_name.to_s
            end

            class << self
              # @param model [PortalModel::Model]
              # @return [String] the static page of the model
              def html(model) = Renderer.new(PortalModel::Locals.build(model)).render(Schema::PORTAL_HTML_TEMPLATE)
            end

            # @return [String]
            def to_html = self.class.html(model)

            # @return [PortalModel::Model] what the page lists and says
            def model
              apps = applications
              cards = capabilities
              running = cards.reject { |card| card.fetch(:state) == :inactive }
              PortalModel::Model.new(
                schema_version: PortalModel::SCHEMA_VERSION,
                texts:,
                applications: apps,
                capabilities: cards,
                sites: static_sites,
                section_titles: section_titles(apps.size, running.size, cards.size),
                legend_roles: legend_roles(running),
                labels: { **Copy.zoom_labels, **Copy.legend_labels, **Copy.sidebar_labels },
                layout_choices: Copy.layout_choices,
                header: Copy.header,
                graph: JSON.parse(graph.to_json_script),
              )
            end

            private

            attr_reader :listing, :modules, :project_name, :site

            # @return [Array] the workspace apps
            def entries = listing.entries

            # @return [PortalArchitecture::Graph]
            def graph = listing.graph

            # @return [String]
            def domain = site.domain

            # @param apps [Integer] the workspace apps
            # @param running [Integer] the capabilities that run
            # @param cards [Integer] every capability
            # @return [Hash{Symbol => Array(String, String)}] title and count label of each section
            def section_titles(apps, running, cards)
              Copy
                .section_titles(apps, running, cards - running)
                .merge(sites: Copy.sites_title(listing.sites.count(&:served?)))
            end

            # @return [Hash] the words of the page, escaped
            def texts
              {
                html_lang: CGI.escapeHTML(I18n.locale.to_s),
                title: Copy.fetch(:title),
                project_name: CGI.escapeHTML(project_name),
                tagline: Copy.fetch(:tagline, project_name:),
                applications_heading: Copy.fetch(:applications),
                capabilities_heading: Copy.fetch(:capabilities),
                open_in_new_tab_label: Copy.fetch(:open_in_new_tab),
                copy_label: Copy.fetch(:copy),
                copied_label: Copy.fetch(:copied),
                details_label: Copy.fetch(:details),
                close_label: Copy.fetch(:close),
                **Copy.flyout_labels,
                theme_toggle_label: Copy.fetch(:theme_toggle),
                site_link_label: Copy.fetch(:site_link),
                footer: Copy.fetch(:footer),
                architecture_label: Copy.fetch(:architecture_label),
              }
            end

            # @return [Array<Hash>] escaped +name+ (the display name), +host+ and +description+ of each workspace app
            def applications
              entries.map do |entry|
                host = CGI.escapeHTML("#{entry.name}.#{domain}")
                presentation = entry.presentation
                {
                  key: Copy.escape(PortalArchitecture::Node.app_id(entry)),
                  name: Copy.escape(presentation.display_name),
                  host:,
                  display_host: Copy.breakable(host),
                  description: Copy.escape(presentation.description),
                  role: SERVICES_ROLE,
                  lifecycle: PortalLifecycle.of_application(entry).to_h,
                  **PortalServices.fields(entry, host, copy: Copy),
                }
              end
            end

            # @return [Array<Hash>] escaped chip fields of each static site; +status+ is nil when it is served
            def static_sites
              listing.sites.map { |placement| Copy.site_chip(placement).merge(role: SITES_ROLE) }
            end

            # @return [Array<Hash>] escaped card fields, the logo as HTML
            def capabilities
              PortalCapabilities
                .for_modules(modules, site)
                .map do |card|
                  card
                    .to_view(copy: Copy, logo: PortalLogo)
                    .merge(role: PortalLanes.role(kind: :capability, capability: card.capability))
                end
            end

            # @param running [Array<Hash>] the capability cards of the graph
            # @return [Array<Hash>] the +name+ and escaped +label+ of the roles of the cards of the graph, from the top
            def legend_roles(running)
              roles = running.map { |card| card.fetch(:role) }
              PortalLanes
                .legend(entries.empty? ? roles : [SERVICES_ROLE, *roles])
                .map { |lane| Copy.legend_role(lane) }
            end
          end
        end
      end
    end
  end
end
