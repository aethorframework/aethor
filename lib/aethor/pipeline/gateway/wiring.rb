# frozen_string_literal: true

require "fileutils"
require "json"
require "yaml"

require_relative "../../adapters/registry"
require_relative "../product_root"
require_relative "table"

module Aethor
  module Pipeline
    module Gateway
      # Writes, beside the Compose file, what the workspace's API gateway reads (+gateway/routes.yml+, the adapter's
      # configuration for the table) and the table itself (+gateway/table.json+), when the stack has a gateway. A
      # stack without one gets nothing.
      module Wiring
        DIRECTORY = "gateway"
        ROUTES = "routes.yml"
        TABLE = "table.json"

        module_function

        # @param compose [Hash] the merged Compose document
        # @param directory [String] where the Compose file goes
        # @param product_root [String]
        # @return [Table, nil] the table written, or nil when the stack has no gateway
        # @raise [Table::Collision] when two services declare one path and method
        def write(compose, directory:, product_root: ProductRoot.current)
          adapter = adapter_in(compose)
          return unless adapter

          Table.build(product_root).tap { |table| write_files(File.join(directory, DIRECTORY), adapter, table) }
        end

        # @param compose [Hash]
        # @return [Class, nil] the gateway adapter whose module is a service of the stack
        def adapter_in(compose)
          services = compose[:services] || compose["services"] || {}
          Aethor::Adapters::Registry.all(:gateway).find do |adapter|
            name = adapter.module_name
            services.key?(name.to_sym) || services.key?(name)
          end
        end

        # @param target [String]
        # @param adapter [Class]
        # @param table [Table]
        # @return [void]
        def write_files(target, adapter, table)
          FileUtils.mkdir_p(target)
          File.write(File.join(target, TABLE), "#{JSON.pretty_generate(table.to_h)}\n")
          File.write(File.join(target, ROUTES), YAML.dump(adapter.route_config(table)))
        end
      end
    end
  end
end
