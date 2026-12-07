# frozen_string_literal: true

require_relative "../config/pack_sources"
require_relative "../config/entries/tool"
require_relative "adapter_tools"

module Aethor
  module Host
    # Lists the host tools to install: those the active adapters need ({AdapterTools}), then the extra ones
    # of +host.tools+ in +local.yml+. A tool is listed once, by name; the adapter's comes first.
    class ToolCatalog
      class << self
        # @return [Array<Aethor::Config::Entries::Tool>]
        def roots
          (AdapterTools.tools + Aethor::Config::PackSources.host_tools).uniq(&:name)
        end

        # Install order across all roots (each tool is its own order).
        # @return [Array<Aethor::Config::Entries::Tool>]
        def entries
          roots.flat_map(&:install_order)
        end

        # @return [Array<Aethor::Config::Entries::Tool>]
        def missing_entries
          entries.reject { |entry| present?(entry) }
        end

        # @param tool [Aethor::Config::Entries::Tool, Hash]
        # @return [Boolean]
        def present?(tool)
          normalize(tool).present?
        end

        # @param tool [Aethor::Config::Entries::Tool, Hash]
        # @return [Aethor::Config::Entries::Tool]
        def normalize(tool)
          tool.is_a?(Aethor::Config::Entries::Tool) ? tool : Aethor::Config::Entries::Tool.new(tool)
        end
      end
    end
  end
end
