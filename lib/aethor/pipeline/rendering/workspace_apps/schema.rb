# frozen_string_literal: true

require "aethor_design"

require_relative "../../../adapters/registry"
require_relative "../schema"
require_relative "../../bound_adapters"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # Constants for workspace Rails app Compose services (Aethor local contract).
        module Schema
          # Container build and runtime defaults.
          module Container
            # The development image a service is built from when its +aethor.yml+ names none (+spec.build.file+)
            # and its checkout has no other ({Workspace::Apps::ServiceManifest::BUILD_FILES}).
            BUILD_FILE = "Dockerfile.dev"
            CONTAINER_APP_ROOT = "/rails"
            DEV_PORT = 3000
            NETWORK_KEY = Rendering::Schema::NETWORK_KEY
          end

          # Health of a workspace app container.
          module Health
            # Rails' health route. The app is healthy once the entrypoint has prepared the
            # database and the server answers, so nothing else runs db:prepare at the same time.
            HEALTH_PATH = "/up"
            HEALTHCHECK_TIMING = {
              interval: "5s",
              timeout: "3s",
              retries: 6,
              # The entrypoint may run bundle install and db:prepare before the server starts.
              start_period: "150s",
            }.freeze

            module_function

            # @param port [Integer] the port the service listens on
            # @param path [String] the health route of the service
            # @return [Hash] the Compose healthcheck of the service
            def healthcheck(port: Container::DEV_PORT, path: HEALTH_PATH)
              {
                test: [
                  "CMD-SHELL",
                  "curl -fsS -o /dev/null http://localhost:#{port}#{path} || exit 1",
                ],
              }.merge(HEALTHCHECK_TIMING)
            end
          end

          # The database service of the workspace apps: the adapter the workspace selected ({BoundAdapters}).
          module Database
            class << self
              # @param graph [Graph::Graph, nil]
              # @return [Class]
              def adapter(graph: nil) = Aethor::Pipeline::BoundAdapters.for(:database, graph:)

              # @return [String] its Compose service
              def service_name(...) = adapter(...).module_name

              # @return [Integer] the port it publishes on the host while the stack publishes ports
              def host_port(...) = adapter(...).host_port

              # @return [String] the database a client connects to first
              def maintenance_database(...) = adapter(...).maintenance_database
            end
          end

          # Portal template file locations.
          module Templates
            # The variables of the identity (aethor-design-system), linked before the components' styles.
            BRAND_STYLES = %w[css/tokens.css].freeze
            PARTIALS_DIR = File.expand_path("templates/partials", __dir__)
            PORTAL_HTML_TEMPLATE = File.expand_path("templates/index.html.erb", __dir__)
            TEMPLATES_DIR = File.expand_path("templates", __dir__)

            module_function

            # @return [Array<String>] every style sheet the page links, in order
            def stylesheets = [*BRAND_STYLES, *AethorDesign::Components.styles]

            # @param name [String] the section, as the page names it (+"sidebar"+)
            # @return [String] path of its partial, +partials/_sidebar.html.erb+
            def partial(name) = File.join(PARTIALS_DIR, "_#{name}.html.erb")
          end

          # The scripts of the page: the components of aethor-design-system, relative to its assets directory.
          module Scripts
            # In the head: the theme runs before first paint, the others wait for the page.
            HEAD = AethorDesign::Components.head_scripts
            # At the end of the page: the parts of the graph, then the graph, which joins them.
            GRAPH = AethorDesign::Components.graph_scripts
          end

          # Portal static assets and the remediation contract message.
          module Portal
            # The fonts of the identity: Exo 2 with its licence (SIL Open Font License 1.1).
            FONT_ASSETS = %w[
              fonts/exo-2-latin-400.woff2
              fonts/exo-2-latin-600.woff2
              fonts/OFL-Exo2.txt
            ].freeze
            # Every file of the rendered portal, relative to its directory and to aethor-design-system's
            # +assets+: the palette, the components, the fonts and the logo. aethor keeps no copy of them.
            ASSETS = [
              *Templates::BRAND_STYLES,
              *AethorDesign::Components.files,
              *FONT_ASSETS,
              "logo/aethor-logo.svg",
            ].freeze
            # Source and path in the rendered portal of each file.
            PORTAL_ASSETS = ASSETS.map { |name| [AethorDesign.path(name), name] }.freeze
            REMEDIATION_CONTRACT =
              "Apply the aethor/ms/aethor-ms-init skill (see Aethor::Workspace::Apps::Contract::Contract)"
          end

          # Environment variable names injected into app services.
          module Environment
            # Extension points (not injected in Phase 1): REDIS_URL, RABBITMQ_URL, etc.
            ENV_DATABASE_URL = "DATABASE_URL"
            # Rails reads this only in development (comma-separated). Leading-dot form
            # allows one subdomain under the platform domain (e.g. cart.aethor.localhost);
            # bare repo alias allows Compose DNS and the health Host of the discovery service (e.g. cart).
            ENV_RAILS_DEVELOPMENT_HOSTS = "RAILS_DEVELOPMENT_HOSTS"
            ENV_SERVICE_NAME = "SERVICE_NAME"
            ENV_SERVICE_REGISTER = "SERVICE_REGISTER"
          end

          # The name and description the workspace declares for a service. An app that reads these
          # variables (the API docs of aethorify do) shows them in place of its own.
          module Identity
            ENV_SERVICE_DISPLAY_NAME = "AETHOR_SERVICE_DISPLAY_NAME"
            ENV_SERVICE_DESCRIPTION = "AETHOR_SERVICE_DESCRIPTION"
          end

          # The service discovery of the stack: the adapter the workspace selected ({BoundAdapters}).
          module Discovery
            class << self
              # @param graph [Graph::Graph, nil]
              # @return [Class]
              def adapter(graph: nil) = Aethor::Pipeline::BoundAdapters.for(:discovery, graph:)

              # @return [String] its Compose service
              def service_name(...) = adapter(...).module_name
            end
          end

          include Container
          include Health
          include Database
          include Templates
          include Portal
          include Environment
          include Identity
          include Discovery
        end
      end
    end
  end
end
