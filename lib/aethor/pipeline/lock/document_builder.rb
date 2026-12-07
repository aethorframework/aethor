# frozen_string_literal: true

module Aethor
  module Pipeline
    module Lock
      # Builds {Document} instances from validated aethor.lock hashes.
      module DocumentBuilder
        module_function

        # @param raw [Hash]
        # @return [Document]
        def build(raw)
          Document.new(
            identity: build_identity(raw),
            snapshot: build_snapshot(raw),
          )
        end

        def build_identity(raw)
          meta = raw.fetch(:metadata)
          Document::Identity.new(
            api_version: raw.fetch(:apiVersion),
            metadata: Document::Metadata.new(
              workspace: meta.fetch(:workspace),
              platform: meta.fetch(:platform),
              profile: meta.fetch(:profile),
            ),
          )
        end

        def build_snapshot(raw)
          Document::Snapshot.new(
            host: build_host(raw.fetch(:host)),
            runtime: build_runtime(raw.fetch(:runtime)),
            modules: build_modules(raw.fetch(:modules)),
            compatibility: build_compatibility(raw.fetch(:compatibility)),
          )
        end

        def build_host(raw)
          Document::Host.new(
            package_manager: raw.fetch(:package_manager),
            runtime_manager: raw.fetch(:runtime_manager),
            tools: build_host_tools(raw.fetch(:tools)),
          )
        end

        def build_host_tools(raw)
          raw.transform_keys(&:to_s).transform_values do |entry|
            Document::HostToolEntry.new(version: entry[:version])
          end
        end

        def build_runtime(raw)
          Document::Runtime.new(
            implementation: raw.fetch(:implementation),
            version: raw[:version],
          )
        end

        def build_modules(raw)
          raw.transform_keys(&:to_s).transform_values do |entry|
            Document::ModuleEntry.new(
              version: entry.fetch(:version),
              image: entry[:image],
              digest: entry[:digest],
            )
          end
        end

        def build_compatibility(raw)
          Document::Compatibility.new(
            lock_schema: raw.fetch(:lock_schema),
            module_count: raw.fetch(:module_count),
          )
        end
      end
    end
  end
end
