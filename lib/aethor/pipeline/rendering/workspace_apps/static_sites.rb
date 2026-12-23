# frozen_string_literal: true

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
        # Each site whose directory exists becomes one Compose service: the directory is mounted read-only in
        # a web server and the ingress routes +<subdomain>.<network domain>+ to it, as for the apps portal.
        # A site whose directory does not exist is left out. Aethor never writes into a directory.
        module StaticSites
          SCOPE = "pipeline.rendering.workspace_apps.static_sites"
          IMAGE = "nginx:alpine"
          DOCUMENT_ROOT = "/usr/share/nginx/html"
          PORT = 80

          # One site that will be rendered, with the host it gets.
          Placement = Data.define(:site, :host)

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
            domain = Domain.normalize(context.view.network_domain)
            placements(context, domain).each do |placement|
              key = :"aethor_site_#{placement.site.name.tr("-", "_")}"
              DocumentSectionMerger.merge!(merged, { services: { key => service(placement) } })
            end
          end

          # @param context [ComposeContext]
          # @param domain [String]
          # @return [Array<Placement>] the sites to render, in the order the providers gave them
          def placements(context, domain)
            sites = sites_of(Aethor::Extensions.static_site_providers)
            Roster.new(sites, reserved(context)).verify
            sites
              .select { |site| File.directory?(site.directory) }
              .map { |site| Placement.new(site:, host: "#{site.subdomain}.#{domain}") }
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
          # @return [Hash] the Compose service
          def service(placement)
            {
              image: IMAGE,
              restart: Rendering::Schema::RESTART_POLICY,
              volumes: ["#{placement.site.directory}:#{DOCUMENT_ROOT}:ro"],
              networks: [Schema::NETWORK_KEY],
              **Networking::IngressWiring.route(host: placement.host, port: PORT),
            }
          end
        end
      end
    end
  end
end
