# frozen_string_literal: true

require_relative "../../pipeline/networking/schema"
require_relative "../../pipeline/rendering/workspace_apps/apps_portal"
require_relative "../../pipeline/resolution/engine"

module Aethor
  module Interactors
    module Concerns
      # The link to the apps portal, for the commands that start or show the stack: the portal is where
      # every service and its API reference are one click away.
      #
      # Including classes get {#announce_apps_portal}, which prints the URL as a +portal+ status line
      # (they must answer +#say_status+).
      module AppsPortalLink
        # The apps portal, when the stack has the ingress that serves it.
        module Portal
          module_function

          # @return [String, nil] the URL, or nil without services, without the ingress module or when the
          #   workspace does not resolve (`aethor doctor` says why)
          def url
            apps = Pipeline::Rendering::WorkspaceApps::AppsPortal
            apps.url if apps.enabled? && ingress?
          rescue Pipeline::Resolution::ResolutionError
            nil
          end

          # @return [Boolean]
          def ingress?
            Pipeline::Resolution::Engine
              .resolve_defaults
              .modules
              .include?(Pipeline::Networking::Schema::INGRESS_MODULE)
          end
        end

        private

        # @return [void]
        def announce_apps_portal
          url = Portal.url
          say_status(:portal, url, :cyan) if url
        end
      end
    end
  end
end
