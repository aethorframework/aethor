# frozen_string_literal: true

require "cgi"
require "erb"
require "fileutils"

require_relative "../compose_merger"
require_relative "../../networking/ingress_wiring"
require_relative "../../pack/workspace/parser"
require_relative "schema"
require_relative "portal_architecture"
require_relative "portal_capabilities"
require_relative "portal_helpers"
require_relative "portal_lanes"
require_relative "portal_layouts"
require_relative "portal_logo"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # Static index page listing workspace apps (OrbStack-style local directory).
        class AppsPortal
          PORTAL_DIR = "apps-portal"
          PORTAL_HOST = "apps"
          SERVICE_KEY = :aethor_apps
          PORTAL_PORT = 80

          # One portal build: the Compose document, its context and the workspace apps.
          Job = Data.define(:merged, :context, :entries) do
            # @return [String]
            def domain = Domain.normalize(context.view.network_domain)

            # @return [Array<String>] active module names
            def modules = Array(context.view.modules).map(&:to_s)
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
            # @return [void]
            def apply(merged, context)
              entries = repository_entries
              return if entries.empty?

              install_portal(Job.new(merged:, context:, entries:))
            end

            private

            # @return [Array]
            def repository_entries
              ::Aethor::Workspace::Repositories::RepositoryCatalog.entries
            end

            # @param job [Job]
            # @return [void]
            def install_portal(job)
              write_assets(page_for(job), job.context.output_path.dirname)
              merge_portal_service(job.merged, job.domain)
            end

            # @param job [Job]
            # @return [Page]
            def page_for(job)
              view = job.context.view
              Page.new(
                listing: Page::Listing.new(entries: job.entries, graph: architecture(job)),
                modules: job.modules,
                project_name: view.workspace_name,
                site: PortalCapabilities::Site.new(domain: job.domain, credentials: view.credentials),
              )
            end

            # @param job [Job]
            # @return [PortalArchitecture::Graph]
            def architecture(job)
              PortalArchitecture.build(
                PortalArchitecture::Source.new(
                  services: job.merged.fetch(:services, {}),
                  apps: job.entries,
                  modules: job.modules,
                  registry: Modules::Registry.load,
                ),
              )
            end

            # @param merged [Hash]
            # @param domain [String]
            # @return [void]
            def merge_portal_service(merged, domain)
              Rendering::DocumentSectionMerger.merge!(merged, { services: { SERVICE_KEY => service(domain) } })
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

            # @param domain [String]
            # @return [Hash]
            def service(domain)
              {
                image: "nginx:alpine",
                restart: Rendering::Schema::RESTART_POLICY,
                volumes: ["./#{PORTAL_DIR}:/usr/share/nginx/html:ro"],
                networks: [Schema::NETWORK_KEY],
                **Networking::IngressWiring.route(host: "#{PORTAL_HOST}.#{domain}", port: PORTAL_PORT),
              }
            end
          end

          # Renders `templates/index.html.erb` with escaped portal locals.
          class Page
            SCOPE = "pipeline.rendering.workspace_apps.apps_portal"
            SERVICES_ROLE = PortalLanes.role(kind: :app)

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

              # @param text [String]
              # @return [String] HTML-escaped text
              def escape(text)
                CGI.escapeHTML(text.to_s)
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
                  layout_choices:,
                }
              end

              # @return [Array<PortalHelpers::LayoutChoice>] an entry of the layout menu for each preset, the
              #   first chosen
              def layout_choices
                PortalLayouts.all.each_with_index.map do |preset, index|
                  name = preset.name
                  PortalHelpers::LayoutChoice.new(
                    preset:,
                    label: fetch(:"layouts.#{name}.name"),
                    hint: fetch(:"layouts.#{name}.hint"),
                    pressed: index.zero?,
                  )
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

            # What the page lists besides the capability cards: the workspace apps and the architecture graph.
            Listing = Data.define(:entries, :graph)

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

            # @return [String]
            def to_html = Renderer.new(template_locals).render(Schema::PORTAL_HTML_TEMPLATE)

            private

            attr_reader :listing, :modules, :project_name, :site

            # @return [Array] the workspace apps
            def entries = listing.entries

            # @return [PortalArchitecture::Graph]
            def graph = listing.graph

            # @return [String]
            def domain = site.domain

            # @return [Hash]
            def template_locals
              apps = applications
              running, available = capabilities.partition { |card| card.fetch(:state) != :inactive }
              texts.merge(
                architecture_data: graph.to_json_script,
                stylesheets: Schema::Templates::STYLES,
                head_scripts: Schema::Scripts::HEAD,
                graph_scripts: Schema::Scripts::GRAPH,
                applications: apps,
                helpers: PortalHelpers::Helpers.new(apps, running, available),
                section_titles: Copy.section_titles(apps.size, running.size, available.size),
                legend_roles: legend_roles(running),
                **Copy.zoom_labels,
                **Copy.legend_labels,
                **Copy.sidebar_labels,
              )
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
                }
              end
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
            # @return [Array<PortalLanes::Lane>] the roles of the cards of the graph, from the top
            def legend_roles(running)
              roles = running.map { |card| card.fetch(:role) }
              PortalLanes.legend(entries.empty? ? roles : [SERVICES_ROLE, *roles])
            end
          end
        end
      end
    end
  end
end
