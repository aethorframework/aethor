# frozen_string_literal: true

require_relative "../../support/validation/optional_facet"
require_relative "schema"

module Aethor
  module Pipeline
    module Modules
      # Builds {Document} instances from validated module manifest hashes.
      module DocumentBuilder
        module_function

        # @param raw [Hash]
        # @param root_path [String]
        # @return [Document]
        def build(raw, root_path: Schema::MODULES_ROOT)
          Document.new(
            identity: build_identity(raw, root_path),
            manifest: build_manifest(raw),
          )
        end

        def build_identity(raw, root_path)
          metadata = raw.fetch(:metadata)
          Document::Identity.new(
            api_version: raw.fetch(:apiVersion),
            metadata: Document::Metadata.new(
              name: metadata.fetch(:name),
              version: metadata[:version],
              description: metadata.fetch(:description),
            ),
            root_path: root_path,
          )
        end

        def build_manifest(raw)
          Document::Manifest.new(
            capabilities: Document::Capabilities.new(provides: Array(raw.fetch(:capabilities).fetch(:provides))),
            dependencies: build_dependencies(raw[:dependencies]),
            assets: build_assets(raw[:assets]),
            health: build_health(raw[:health]),
          )
        end

        def build_dependencies(raw)
          Support::Validation::OptionalFacet.map(raw) do |section|
            Document::Dependencies.new(
              modules: Array(section[:modules]),
              capabilities: Array(section[:capabilities]),
            )
          end
        end

        def build_assets(raw)
          Support::Validation::OptionalFacet.map(raw) do |section|
            Document::Assets.new(compose: section[:compose])
          end
        end

        def build_health(raw)
          Support::Validation::OptionalFacet.map(raw) do |section|
            Document::Health.new(type: section[:type], test: section[:test])
          end
        end
      end
    end
  end
end
