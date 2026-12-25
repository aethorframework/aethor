# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "../../gateway/table"
require_relative "../../product_root"
require_relative "../../resolution/engine"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Checks the routes of the API gateway, when the profile declares one: every path of the services' OpenAPI
        # documents has one owner, as `aethor up` will need. Two services declaring one path and method are an error
        # before the render meets them.
        class Gateway
          SCOPE = "pipeline.doctor.checks.gateway"

          class << self
            # @return [Symbol]
            def id = :gateway

            # @return [Symbol]
            def section = :services

            # @return [Finding]
            def call
              return Base.ok(id, I18n.t("#{SCOPE}.off")) unless declared?

              routes = Pipeline::Gateway::Table.build(ProductRoot.current).routes
              Base.ok(id, I18n.t("#{SCOPE}.ok", count: routes.size))
            rescue Pipeline::Gateway::Table::Collision => error
              Base.error(id, error.message, I18n.t("#{SCOPE}.collision_resolution"))
            end

            private

            # @return [Boolean] whether the profile activates the module of a gateway adapter
            def declared?
              modules = ::Aethor::Pipeline::Resolution::Engine.resolve_defaults.modules
              Aethor::Adapters::Registry.all(:gateway).any? { |adapter| modules.include?(adapter.module_name) }
            end
          end
        end
      end
    end
  end
end
