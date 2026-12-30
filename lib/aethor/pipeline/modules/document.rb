# frozen_string_literal: true

require "pathname"

require_relative "document_builder"
require_relative "schema"

module Aethor
  module Pipeline
    module Modules
      # Immutable representation of a validated module manifest.
      class Document
        # Module manifest metadata.
        Metadata = Data.define(:name, :version, :description)
        # Capability tokens fulfilled by the module.
        Capabilities = Data.define(:provides)
        # Other modules and capabilities required before this module starts.
        Dependencies = Data.define(:modules, :capabilities)
        # Runtime asset references owned by the module.
        Assets = Data.define(:compose)
        # Health probe metadata for lifecycle checks.
        Health = Data.define(:type, :test) do
          # @return [String] what the check asks: +GET /ping+ for a route, or the command it runs
          def probe = type == "http" ? "GET #{test}" : test
        end
        # Document identity and filesystem root.
        Identity = Data.define(:api_version, :metadata, :root_path)
        # Manifest sections describing capabilities and assets.
        Manifest = Data.define(:capabilities, :dependencies, :assets, :health)

        attr_reader :identity, :manifest

        # @param identity [Identity]
        # @param manifest [Manifest]
        def initialize(identity:, manifest:)
          @identity = identity
          @manifest = manifest
          freeze
        end

        # @return [String]
        def api_version = identity.api_version

        # @return [Metadata]
        def metadata = identity.metadata

        # @return [String]
        def root_path = identity.root_path

        # @return [Capabilities]
        def capabilities = manifest.capabilities

        # @return [Dependencies, nil]
        def dependencies = manifest.dependencies

        # @return [Assets, nil]
        def assets = manifest.assets

        # @return [Health, nil]
        def health = manifest.health

        # @return [String, nil] what its health check asks (see {Health#probe}), nil when it declares none
        def health_probe
          health.probe if health
        end

        # @param token [String]
        # @return [Boolean]
        def provides?(token)
          capabilities.provides.include?(token.to_s)
        end

        # @return [Pathname, nil]
        def compose_path
          return unless assets&.compose

          Pathname.new(Schema::MODULES_ROOT).join("..", assets.compose).expand_path
        end

        class << self
          # @param raw [Hash]
          # @param root_path [String]
          # @return [Document]
          def build(raw, root_path: Schema::MODULES_ROOT)
            DocumentBuilder.build(raw, root_path:)
          end
        end
      end
    end
  end
end
