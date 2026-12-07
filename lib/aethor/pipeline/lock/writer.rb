# frozen_string_literal: true

require "yaml"

require_relative "schema"

module Aethor
  module Pipeline
    module Lock
      # Serializes aethor.lock documents to YAML.
      class Writer
        class << self
          # @param document [Document]
          # @param path [String, nil]
          # @return [String]
          def write(document, path: Schema.path)
            new(document, path:).write
          end
        end

        # @param document [Document]
        # @param path [String]
        def initialize(document, path: Schema.path)
          @document = document
          @path = path
        end

        # @return [String]
        def write
          content = YAML.dump(DocumentHash.call(document))
          File.write(path, content)
          content
        end

        private

        attr_reader :document, :path

        # Builds the YAML-ready hash for a lock document.
        module DocumentHash
          module_function

          # @param document [Document]
          # @return [Hash]
          def call(document)
            {
              "apiVersion" => document.api_version,
              "kind" => Schema::KIND,
              "metadata" => metadata_hash(document.metadata),
              "host" => host_hash(document.host),
              "runtime" => runtime_hash(document.runtime),
              "modules" => modules_hash(document.modules),
              "compatibility" => compatibility_hash(document.compatibility),
            }
          end

          # @param metadata [Document::Metadata]
          # @return [Hash]
          def metadata_hash(metadata)
            {
              "workspace" => metadata.workspace,
              "platform" => metadata.platform,
              "profile" => metadata.profile,
            }
          end

          # @param host [Document::Host]
          # @return [Hash]
          def host_hash(host)
            {
              "package_manager" => host.package_manager,
              "runtime_manager" => host.runtime_manager,
              "tools" => host_tools_hash(host.tools),
            }
          end

          # @param tools [Hash{String => Document::HostToolEntry}]
          # @return [Hash]
          def host_tools_hash(tools)
            tools.sort_by { |name, _| name }.each_with_object({}) do |(name, entry), result|
              result[name] = host_tool_entry_hash(entry)
            end
          end

          # @param entry [Document::HostToolEntry]
          # @return [Hash]
          def host_tool_entry_hash(entry)
            compact_hash("version" => entry.version)
          end

          # @param runtime [Document::Runtime]
          # @return [Hash]
          def runtime_hash(runtime)
            hash = { "implementation" => runtime.implementation }
            version = runtime.version
            hash["version"] = version if version
            hash
          end

          # @param modules [Hash{String => Document::ModuleEntry}]
          # @return [Hash]
          def modules_hash(modules)
            modules.sort_by { |name, _| name }.each_with_object({}) do |(name, entry), result|
              result[name] = module_entry_hash(entry)
            end
          end

          # @param entry [Document::ModuleEntry]
          # @return [Hash]
          def module_entry_hash(entry)
            compact_hash(
              "version" => entry.version,
              "image" => entry.image,
              "digest" => entry.digest,
            )
          end

          # @param hash [Hash]
          # @return [Hash]
          def compact_hash(hash)
            hash.compact
          end

          # @param compatibility [Document::Compatibility]
          # @return [Hash]
          def compatibility_hash(compatibility)
            {
              "lock_schema" => compatibility.lock_schema,
              "module_count" => compatibility.module_count,
            }
          end
        end
      end
    end
  end
end
