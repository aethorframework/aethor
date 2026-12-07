# frozen_string_literal: true

require_relative "../adapters/registry"
require_relative "pack_sources"

module Aethor
  module Config
    # Resolves the runtime manager from +host.runtime_manager+ of +local.yml+ and delegates
    # to its adapter.
    #
    # Public methods other than {.name} / {.adapter} / {.known?} define the adapter contract,
    # which {Adapters::Registry} checks.
    module RuntimeManager
      DEFAULT_NAME = PackSources::RUNTIME_MANAGER_DEFAULT
      DEFAULT_ADAPTER = DEFAULT_NAME

      class << self
        # @param name [String]
        # @return [Boolean]
        def known?(name)
          Adapters::Registry.ids(:runtime_managers).include?(name.to_s)
        end

        # @param config_path [String]
        # @return [String] configured runtime manager id
        def name(config_path = PackSources.local_configuration_path)
          PackSources.runtime_manager(config_path)
        end

        # @param config_path [String]
        # @return [Class] the runtime manager adapter
        def adapter(config_path = PackSources.local_configuration_path)
          load_adapter_class(config_path)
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

        def load_adapter_class(config_path)
          manager_name = name(config_path)
          Adapters::Registry.find(:runtime_managers, manager_name) ||
            raise(KeyError, "Runtime manager adapter not found: #{manager_name}")
        end
      end
    end
  end
end
