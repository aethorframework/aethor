# frozen_string_literal: true

require_relative "../../../pipeline/rendering/workspace_apps/schema"

module Aethor
  module Workspace
    module Apps
      module ServiceManifest
        # The schema's defaults, from the constants the stack already renders with.
        DEFAULTS = {
          dockerfile: Pipeline::Rendering::WorkspaceApps::Schema::DOCKERFILE_DEV,
          workdir: Pipeline::Rendering::WorkspaceApps::Schema::CONTAINER_APP_ROOT,
          port: Pipeline::Rendering::WorkspaceApps::Schema::DEV_PORT,
          health: Pipeline::Rendering::WorkspaceApps::Schema::HEALTH_PATH,
          database: "postgresql",
        }.freeze

        # How the service names and describes itself (`metadata` of its `aethor.yml`); each is nil when the
        # file does not say.
        Identity = Data.define(:name, :display_name, :description) do
          class << self
            # @param metadata [Hash] the `metadata` of a manifest, with string keys
            # @return [Identity]
            def from(metadata)
              new(
                name: metadata["name"],
                display_name: metadata["displayName"],
                description: metadata["description"],
              )
            end
          end
        end

        # What the stack renders a service from: the values of its `aethor.yml`, each with the default of
        # the schema when the file does not say. A service with no file gets all the defaults.
        Settings = Data.define(
          :dockerfile,
          :workdir,
          :port,
          :health,
          :database,
          :requires,
          :openapi,
          :versions,
          :identity,
        ) do
          class << self
            # @param spec [Hash] the `spec` of a manifest, with string keys
            # @param metadata [Hash] the `metadata` of the manifest, with string keys
            # @return [Settings]
            def from(spec, metadata = {})
              api = spec.fetch("api", {})
              new(
                identity: Identity.from(metadata),
                dockerfile: spec.dig("build", "dockerfile") || DEFAULTS.fetch(:dockerfile),
                workdir: spec.dig("build", "workdir") || DEFAULTS.fetch(:workdir),
                port: spec.dig("http", "port") || DEFAULTS.fetch(:port),
                health: spec.dig("http", "health") || DEFAULTS.fetch(:health),
                database: spec.dig("database", "engine") || DEFAULTS.fetch(:database),
                requires: spec.fetch("requires", []),
                openapi: api["openapi"],
                versions: api.fetch("versions", []),
              )
            end

            # @return [Settings] a service that declares nothing
            def defaults
              from({})
            end
          end

          # @return [Boolean] whether the service has a database (`spec.database.engine` is not `none`)
          def database?
            database != "none"
          end
        end
      end
    end
  end
end
