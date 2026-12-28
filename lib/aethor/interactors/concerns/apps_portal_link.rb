# frozen_string_literal: true

require_relative "../../pipeline/networking/schema"
require_relative "../../pipeline/rendering/workspace_apps/apps_portal"
require_relative "../../pipeline/rendering/workspace_apps/static_sites"
require_relative "../../pipeline/resolution/engine"

module Aethor
  module Interactors
    module Concerns
      # The link to the apps portal, for the commands that start or show the stack: the portal is where
      # every service and its API reference are one click away.
      #
      # Including classes get {#announce_apps_portal}, which prints the URL as a +portal+ status line and one
      # line per static site under it (they must answer +#say_status+).
      module AppsPortalLink
        # The colour of the line of a static site: served, or waiting for a step.
        SITE_COLORS = { true => :cyan, false => :yellow }.freeze

        # The apps portal, when the stack has the ingress that serves it.
        module Portal
          module_function

          # @return [String, nil] the URL, or nil without services, without the ingress module or when the
          #   workspace does not resolve (`aethor doctor` says why)
          def url
            apps = Pipeline::Rendering::WorkspaceApps::AppsPortal
            return unless apps.enabled?

            Extensions.portal_url { apps.default_domain } || (apps.url if ingress?)
          rescue Pipeline::Resolution::ResolutionError
            nil
          end

          # @return [Array<Pipeline::Rendering::WorkspaceApps::StaticSites::Placement>] the static sites the
          #   extensions offer, in the domain of the portal
          def sites
            return [] if Extensions.static_site_providers.empty?

            Pipeline::Rendering::WorkspaceApps::StaticSites.listing(
              domain: Pipeline::Rendering::WorkspaceApps::AppsPortal.default_domain,
            )
          end

          # @return [Boolean]
          def ingress?
            Pipeline::Resolution::Engine
              .resolve_defaults
              .modules
              .any? { |name| Pipeline::Networking::Schema.ingress_module?(name) }
          end
        end

        private

        # Prints the portal and, under it, one line per static site an extension offers: its URL when it is
        # served, else its state and the step that moves it on.
        #
        # @return [void]
        def announce_apps_portal
          url = Portal.url
          return unless url

          say_status(:portal, url, :cyan)
          Portal.sites.each do |site|
            say_status(*site.line, SITE_COLORS.fetch(site.served?))
          end
        end
      end
    end
  end
end
