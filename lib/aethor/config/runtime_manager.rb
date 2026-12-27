# frozen_string_literal: true

require_relative "../adapters/registry"
require_relative "host_file"
require_relative "pack_sources"

module Aethor
  module Config
    # Resolves the runtime manager the host chose (+runtime_manager+ of the host's file), else the one
    # +host.runtime_manager+ of +local.yml+ names, and delegates to its adapter.
    #
    # Public methods other than {.name} / {.adapter} / {.known?} define the adapter contract,
    # which {Adapters::Registry} checks.
    module RuntimeManager
      DEFAULT_NAME = PackSources::RUNTIME_MANAGER_DEFAULT
      DEFAULT_ADAPTER = DEFAULT_NAME
      KEY = "runtime_manager"

      class << self
        # @param name [String]
        # @return [Boolean]
        def known?(name)
          Adapters::Registry.ids(:runtime_managers).include?(name.to_s)
        end

        # @param config_path [String]
        # @return [String] configured runtime manager id
        def name(config_path = PackSources.local_configuration_path)
          host_choice || PackSources.runtime_manager(config_path)
        end

        # The runtime manager of the host, outside any workspace: the host's choice, else the default.
        #
        # @return [Class]
        def host_adapter
          find_adapter(host_choice || DEFAULT_NAME)
        end

        # @return [String, nil] +runtime_manager+ of the host's file
        def host_choice
          HostFile.default.value(KEY)
        end

        # @param config_path [String]
        # @return [Class] the runtime manager adapter
        def adapter(config_path = PackSources.local_configuration_path)
          find_adapter(name(config_path))
        end

        # @return [Boolean]
        def available?
          adapter.available?
        end

        # @param tools [Array<String>]
        # @param chdir [String, nil]
        # @return [Boolean]
        def install(*, **)
          adapter.install(*, **)
        end

        # @param tools [Array<String>]
        # @param chdir [String, nil]
        # @return [Boolean]
        def use(*, **)
          adapter.use(*, **)
        end

        # @param tools [Array<String>]
        # @return [Boolean]
        def uninstall(*tools)
          adapter.uninstall(*tools)
        end

        # @return [Array<String>]
        def list
          adapter.list
        end

        # @param command_parts [Array<String>]
        # @param chdir [String, nil]
        # @param tools [Array<String>] optional tool specs (e.g. +"ruby@4.0.5"+)
        # @return [Boolean]
        def exec(*command_parts, chdir: nil, tools: [])
          adapter.exec(*command_parts, chdir: chdir, tools: tools)
        end

        private

        def find_adapter(manager_name)
          Adapters::Registry.find(:runtime_managers, manager_name) ||
            raise(KeyError, "Runtime manager adapter not found: #{manager_name}")
        end
      end
    end
  end
end
