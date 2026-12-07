# frozen_string_literal: true

require_relative "host_snapshot"
require_relative "document"
require_relative "image_catalog"
require_relative "schema"

module Aethor
  module Pipeline
    module Lock
      # Builds a aethor.lock from a resolved platform definition.
      class Generator
        # Resolved definition metadata keys mapped to lock metadata keys.
        METADATA_KEYS = { workspace_name: :workspace, platform_name: :platform, profile_name: :profile }.freeze

        class << self
          # @param definition [Resolution::ResolvedDefinition]
          # @param registry [Modules::Registry]
          # @return [Document]
          def generate(definition:, registry:)
            new(definition:, registry:).generate
          end
        end

        # @param definition [Resolution::ResolvedDefinition]
        # @param registry [Modules::Registry]
        def initialize(definition:, registry:)
          @definition = definition
          @registry = registry
        end

        # @return [Document]
        def generate
          modules = build_modules
          Document.new(
            identity: Document::Identity.new(api_version: Schema::API_VERSION, metadata: build_metadata),
            snapshot: Document::Snapshot.new(
              host: HostSnapshot.capture,
              runtime: build_runtime,
              modules: modules.freeze,
              compatibility: Document::Compatibility.new(
                lock_schema: Schema::API_VERSION,
                module_count: modules.size,
              ),
            ),
          )
        end

        private

        attr_reader :definition, :registry

        # @return [Document::Metadata]
        def build_metadata
          Document::Metadata.new(**definition.metadata.to_h.transform_keys(METADATA_KEYS))
        end

        # @return [Document::Runtime]
        def build_runtime
          Document::Runtime.new(
            implementation: definition.runtime.implementation,
            version: nil,
          )
        end

        # @return [Hash{String => Document::ModuleEntry}]
        def build_modules
          definition.modules.each_with_object({}) do |module_name, entries|
            document = registry.find(module_name)
            next unless document

            version = resolved_capability_version(module_name) || document.metadata.version

            entries[module_name] = Document::ModuleEntry.new(
              version: version,
              image: ImageCatalog.image_for(document, version: version),
              digest: nil,
            )
          end
        end

        # @param module_name [String]
        # @return [String, nil]
        def resolved_capability_version(module_name)
          definition.capabilities
            .find { |cap| cap.modules.include?(module_name) }
            &.version
        end
      end
    end
  end
end
