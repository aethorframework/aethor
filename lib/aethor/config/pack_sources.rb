# frozen_string_literal: true

require_relative "../adapters/registry"
require "yaml"

require_relative "../pipeline/pack/workspace/parser"
require_relative "../pipeline/product_root"
require_relative "../pipeline/pack/paths"
require_relative "../pipeline/pack/loader"
require_relative "../pipeline/pack/skipped_services"
require_relative "../support/host_os"
require_relative "entries/tool"
require_relative "entries/repository"
require_relative "../pipeline/pack/local_source"

module Aethor
  module Config
    # Reads configuration from the workspace document and the +host:+ section of +local.yml+.
    module PackSources
      # Fallback when +local.yml+ omits +host.runtime_manager+: the id of the default runtime manager adapter.
      RUNTIME_MANAGER_DEFAULT = Aethor::Adapters::Registry.ids(:runtime_managers).first

      class << self
        # @return [String] the local configuration of the pack, or the packaged default
        # @raise [Pipeline::Pack::ValidationError] outside a pack, or when the pack still has +workstation.yml+
        def local_configuration_path
          root = Pipeline::ProductRoot.require_pack!
          Pipeline::Pack::Loader.refuse_retired_files(root)
          Pipeline::Pack::Paths.local_configuration_path(root)
        end

        # Host tools for the current OS (+all+ then +macos+/+linux+).
        #
        # @param config_path [String]
        # @param os_key [Symbol]
        # @return [Array<Aethor::Config::Entries::Tool>]
        def host_tools(config_path = local_configuration_path, os_key: Support::HostOs.os_key)
          tools_for(raw(config_path).dig(:host, :tools), os_key:)
        end

        # @param tools [Hash, Array, nil] tools in the shape of +host.tools+ (+all+, +macos+, +linux+)
        # @param os_key [Symbol]
        # @param required_by [String, nil] what needs them, for messages
        # @return [Array<Aethor::Config::Entries::Tool>] those of every OS, then those of +os_key+
        def tools_for(tools, os_key: Support::HostOs.os_key, required_by: nil)
          flatten_host_tools(tools, os_key:).map { |entry| Entries::Tool.new(entry.merge(required_by:)) }
        end

        # @param config_path [String]
        # @return [String, nil] +runtime.implementation+ of the local configuration
        def runtime_implementation(config_path = local_configuration_path)
          raw(config_path).dig(:runtime, :implementation)&.to_s
        end

        # @param config_path [String]
        # @return [String]
        def runtime_manager(config_path = local_configuration_path)
          raw(config_path).dig(:host, :runtime_manager) || RUNTIME_MANAGER_DEFAULT
        rescue Errno::ENOENT
          RUNTIME_MANAGER_DEFAULT
        end

        # @param root [String] the product root; the current one by default
        # @return [Array<Aethor::Config::Entries::Repository>] the services of this machine: those of
        #   workspace.yml without the ones +services.skip+ leaves out
        # @raise [Pipeline::Pack::ValidationError] when +root+ is not a pack or its workspace.yml is invalid
        def repositories(root = Pipeline::ProductRoot.current)
          path = Pipeline::Pack::Paths.workspace_path(Pipeline::ProductRoot.require_pack!(root))
          document = Pipeline::Pack::Workspace::Parser.load(path).without(skipped_services(root))
          document.repositories.map { |entry| repository_entry(entry, root) }
        end

        # @param root [String]
        # @return [Array<String>] the services declared and left out on this machine, in workspace.yml order
        def skipped_services(root = Pipeline::ProductRoot.current)
          Pipeline::Pack::SkippedServices.names(root)
        end

        # @return [Array<String>] the skipped names that workspace.yml declares
        def declared_skipped_services
          skipped = skipped_services
          Pipeline::Pack::Workspace::Parser.load.services.map(&:name).select { |name| skipped.include?(name) }
        end

        private

        def flatten_host_tools(tools, os_key:)
          return Array(tools) unless tools.is_a?(Hash)

          shared = Array(tools[:all] || tools["all"])
          scoped = Array(tools[os_key] || tools[os_key.to_s])
          shared + scoped
        end

        def repository_entry(entry, root)
          Entries::Repository.new(
            root:,
            alias: entry.repo_alias,
            remote: entry.remote,
            branch: entry.branch,
            discovery_register: entry.discovery_register?,
            display_name: entry.display_name,
            description: entry.description,
          )
        end

        # The local configuration the path stands for: built from the workspace's contract and the host's file
        # when +workspace.yml+ declares one ({Pipeline::Pack::LocalSource}), else the file itself.
        def raw(config_path)
          root = File.dirname(config_path, 2)
          return Pipeline::Pack::LocalSource.raw(root) if Pipeline::Pack::LocalSource.from_contract?(root)

          YAML.safe_load_file(config_path, symbolize_names: true) || {}
        end
      end
    end
  end
end
