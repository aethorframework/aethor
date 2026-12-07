# frozen_string_literal: true

require_relative "document_builder"
require_relative "schema"

module Aethor
  module Pipeline
    module Lock
      # Immutable representation of a validated aethor.lock file.
      class Document
        # Lock profile identifiers.
        Metadata = Data.define(:workspace, :platform, :profile)
        # Pinned container runtime metadata.
        Runtime = Data.define(:implementation, :version)
        # Pinned host package manager, runtime manager, and tool versions.
        Host = Data.define(:package_manager, :runtime_manager, :tools)
        # Pinned host tool version metadata.
        HostToolEntry = Data.define(:version)
        # Pinned module version and optional image metadata.
        ModuleEntry = Data.define(:version, :image, :digest)
        # Compatibility metadata for upgrade checks.
        Compatibility = Data.define(:lock_schema, :module_count)
        # Document identity.
        Identity = Data.define(:api_version, :metadata)
        # Pinned runtime, host, modules, and compatibility snapshot.
        Snapshot = Data.define(:host, :runtime, :modules, :compatibility)

        attr_reader :identity, :snapshot

        # @param identity [Identity]
        # @param snapshot [Snapshot]
        def initialize(identity:, snapshot:)
          @identity = identity
          @snapshot = snapshot
          freeze
        end

        # @return [String]
        def api_version = identity.api_version

        # @return [Metadata]
        def metadata = identity.metadata

        # @return [Host]
        def host = snapshot.host

        # @return [Runtime]
        def runtime = snapshot.runtime

        # @return [Hash{String => ModuleEntry}]
        def modules = snapshot.modules

        # @return [Compatibility]
        def compatibility = snapshot.compatibility

        # @param name [String]
        # @return [HostToolEntry, nil]
        def host_tool_entry(name)
          host.tools[name.to_s]
        end

        # @param name [String]
        # @return [ModuleEntry, nil]
        def module_entry(name)
          modules[name.to_s]
        end

        class << self
          # @param raw [Hash]
          # @return [Document]
          def build(raw)
            DocumentBuilder.build(raw)
          end
        end
      end
    end
  end
end
