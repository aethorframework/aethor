# frozen_string_literal: true

require "yaml"

require_relative "../adapters/registry"
require_relative "../config/pack_sources"
require_relative "../config/runtime_manager"
require_relative "../pipeline/resolution/engine"
require_relative "../support/host_os"

module Aethor
  module Host
    # The host tools the active adapters need, so a pack does not have to list them: the container runtime
    # of +runtime.implementation+, the runtime manager of +host.runtime_manager+, and the capability adapters
    # of the modules the active profile resolves to.
    #
    # An adapter declares its tools in +tools.yml+, in the directory named after its file (+<id>.rb+ and
    # +<id>/tools.yml+), in the shape of +host:+ in +local.yml+ (+tools+ per OS). One without the file
    # needs nothing.
    module AdapterTools
      FILE = "tools.yml"

      module_function

      # @param os_key [Symbol]
      # @return [Array<Aethor::Config::Entries::Tool>]
      def tools(os_key: Support::HostOs.os_key)
        adapters.flat_map do |label, adapter|
          Config::PackSources.tools_for(declared(adapter), os_key:, required_by: label)
        end
      end

      # @param adapter [Class]
      # @return [Hash, nil] +tools+ of the adapter's +tools.yml+, or nil when it has none
      def declared(adapter)
        path = file_for(adapter)
        return unless path && File.file?(path)

        YAML.safe_load_file(path, symbolize_names: true)&.dig(:tools)
      end

      # @param adapter [Class]
      # @return [String, nil] where the adapter's +tools.yml+ goes, or nil for a class without a source file
      def file_for(adapter)
        name = adapter.name
        source, = name && Object.const_source_location(name)
        source && File.join(source.delete_suffix(".rb"), FILE)
      end

      # @return [Array<Array(String, Class)>] each active adapter with the label messages name it by
      def adapters
        [
          *runtime,
          ["runtime manager #{Config::RuntimeManager.name}",
           Config::RuntimeManager.adapter],
          *capabilities,
        ]
      end

      # @return [Array<Array(String, Class)>]
      def runtime
        id = Config::PackSources.runtime_implementation
        adapter = id && Adapters::Registry.find(:runtime, id)
        adapter ? [["runtime #{id}", adapter]] : []
      end

      # @return [Array<Array(String, Class)>] none when the profile does not resolve (the doctor says why)
      def capabilities
        Pipeline::Resolution::Engine.resolve_defaults.modules.filter_map do |module_name|
          adapter = Adapters::Registry.service(module_name)
          [module_name.to_s, adapter] if adapter
        end
      rescue Pipeline::Resolution::ResolutionError, Pipeline::Pack::ValidationError
        []
      end
    end
  end
end
