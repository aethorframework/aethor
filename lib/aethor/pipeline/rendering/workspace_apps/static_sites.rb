# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "../../../extensions"
require_relative "../../../workspace/repositories/repository_catalog"
require_relative "../../networking/ingress_wiring"
require_relative "../../product_root"
require_relative "../compose_merger"
require_relative "../errors"
require_relative "apps_portal"
require_relative "fragment_builder"
require_relative "schema"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # The directories of static files that extensions ask aethor to serve (+extension.static_sites+).
        #
        # Each served site (turned on, its directory there) becomes one Compose service: the directory is mounted
        # read-only in a web server and the ingress routes +<subdomain>.<network domain>+ to it, as for the apps
        # portal. A site that is off or not built gets no service; {.placements} and {.listing} still give it, with
        # its state, for the portal and the commands that show it. Aethor never writes into a directory.
        module StaticSites
          SCOPE = "pipeline.rendering.workspace_apps.static_sites"
          # The command a person runs to read the step that moves a site on, from the extension's doctor check.
          DOCTOR = "aethor doctor"

          # One site an extension offers, with the host it gets when it is served.
          Placement = Data.define(:site, :host) do
            # @return [Symbol] +:off+, +:not_built+ or +:served+ ({Aethor::Extensions::StaticSite#state})
            def state = site.state

            # @return [Boolean] whether the stack serves it
            def served? = state == :served

            # @return [String] its URL
            def url = "https://#{host}"

            # @return [String] the Compose service that serves it ({StaticSites.service_name})
            def service = StaticSites.service_name(site)

            # @return [Array(String, String)] its name and what a command prints for it: the URL when it is served,
            #   else {#status_text}
            def line = [site.name, status_text || url]

            # What a person reads about a site that is not served: its state, and the extension's hint when it
            # gave one (`not built: <hint>`).
            #
            # @return [String, nil] nil for a served site
            def status_text
              return if served?

              hint = site.hint
              hint ? I18n.t("#{SCOPE}.with_hint", state: state_text, hint:) : state_text
            end

            # The command the chip of the apps portal offers, to copy, for a site that is not served and whose
            # extension gave a hint: the chip already looks inactive, so it only says where to read the step. The
            # step itself is the extension's to explain, in its doctor check.
            #
            # @return [String, nil] +aethor doctor+, or nil for a served site or one without a hint
            def chip_command
              DOCTOR if !served? && site.hint
            end

            # What the chip of the apps portal says for a site that is not served: {#chip_command}, else the state.
            #
            # @return [String, nil] nil for a served site
            def chip_text
              return if served?

              chip_command || state_text
            end

            private

            def state_text = I18n.t("#{SCOPE}.states.#{state}")
          end

          # The sites the providers gave, checked together: names and subdomains are unique, and no subdomain
          # belongs to something else.
          class Roster
            # @param sites [Array<Aethor::Extensions::StaticSite>]
            # @param reserved [Hash{String => Symbol}] the subdomains that are taken, with what takes them
            def initialize(sites, reserved)
              @sites = sites
              @reserved = reserved
            end

            # @return [void]
            # @raise [RenderError]
            def verify
              duplicate_name
              duplicate_subdomain
              reserved_subdomain
            end

            private

            attr_reader :sites, :reserved

            def duplicate_name
              name = sites.map(&:name).tally.find { |_, count| count > 1 }&.first
              fail_with(:duplicate_name, name:) if name
            end

            def duplicate_subdomain
              first, second = sites.group_by(&:subdomain).values.find { |group| group.size > 1 }
              return unless first

              fail_with(:duplicate_subdomain, first: first.name, second: second.name, subdomain: first.subdomain)
            end

            def reserved_subdomain
              site = sites.find { |candidate| reserved.key?(candidate.subdomain) }
              fail_with(:reserved_subdomain, **site.to_h.slice(:name, :subdomain), owner: owner_of(site)) if site
            end

            def owner_of(site)
              I18n.t("#{SCOPE}.owner.#{reserved.fetch(site.subdomain)}")
            end

            def fail_with(key, **values)
              raise RenderError, I18n.t("#{SCOPE}.#{key}", **values)
            end
          end

          module_function

          # @param merged [Hash] the Compose document being built
          # @param context [ComposeContext]
          # @return [void]
          # @raise [RenderError] when two sites clash, or a subdomain belongs to something else
          def apply(merged, context)
            render(merged, placements(context), hosting(context.view.static_hosting))
          end

          # @param merged [Hash] the Compose document being built
          # @param placements [Array<Placement>] from {.placements}
          # @param hosting [Class] the static hosting adapter ({.hosting})
          # @return [void]
          def render(merged, placements, hosting)
            placements.select(&:served?).each do |placement|
              key = placement.service.to_sym
              DocumentSectionMerger.merge!(merged, { services: { key => service(placement, hosting) } })
            end
          end

          # @param site [Aethor::Extensions::StaticSite]
          # @return [String] the Compose service that serves it (+aethor_site_<name>+)
          def service_name(site) = "aethor_site_#{site.name.tr("-", "_")}"

          # @return [Array<String>] the Compose services of the sites the stack serves (those turned on and built)
          def services
            sites_of(Aethor::Extensions.static_site_providers)
              .select { |site| site.state == :served }
              .map { |site| service_name(site) }
          end

          # @param id [String] +network.static_hosting+ of the configuration (the default adapter when it says nothing)
          # @return [Class] its adapter
          # @raise [RenderError] when no adapter has that id
          def hosting(id)
            Aethor::Adapters::Registry.find(:static_hosting, id.to_s) ||
              raise(RenderError, I18n.t("#{SCOPE}.unknown_hosting", id:))
          end

          # Every site the providers offer, whatever its state, checked together (an off site still may not clash).
          #
          # @param context [ComposeContext]
          # @return [Array<Placement>] in the order the providers gave them
          # @raise [RenderError] when two sites clash, or a subdomain belongs to something else
          def placements(context)
            sites = sites_of(Aethor::Extensions.static_site_providers)
            Roster.new(sites, reserved(context)).verify
            place(sites, Domain.normalize(context.view.network_domain))
          end

          # The sites, for a command that shows them next to the apps portal; not checked for clashes (rendering
          # the stack does that).
          #
          # @param domain [String] the network domain
          # @return [Array<Placement>]
          def listing(domain:)
            place(sites_of(Aethor::Extensions.static_site_providers), Domain.normalize(domain))
          end

          # @param sites [Array<Aethor::Extensions::StaticSite>]
          # @param domain [String]
          # @return [Array<Placement>]
          def place(sites, domain)
            sites.map { |site| Placement.new(site:, host: "#{site.subdomain}.#{domain}") }
          end

          # @param providers [Array<#entries>]
          # @return [Array<Aethor::Extensions::StaticSite>]
          def sites_of(providers)
            root = ProductRoot.current
            providers.flat_map { |provider| provider.entries(product_root: root) }
          end

          # @param context [ComposeContext]
          # @return [Hash{String => Symbol}] the subdomains that are taken, with what takes them
          def reserved(context)
            services = ::Aethor::Workspace::Repositories::RepositoryCatalog.entries.map(&:name)
            modules = Array(context.view.modules).map(&:to_s)
            { AppsPortal::PORTAL_HOST => :portal }
              .merge(modules.to_h { |name| [name, :module] })
              .merge(services.to_h { |name| [name, :service] })
          end

          # @param placement [Placement]
          # @param hosting [Class] the static hosting adapter
          # @return [Hash] the Compose service
          def service(placement, hosting)
            {
              image: hosting.image,
              restart: Rendering::Schema::RESTART_POLICY,
              volumes: ["#{placement.site.directory}:#{hosting.document_root}:ro"],
              networks: [Schema::NETWORK_KEY],
              **Networking::IngressWiring.route(host: placement.host, port: hosting.port),
            }
          end
        end
      end
    end
  end
end
