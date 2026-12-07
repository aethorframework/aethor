# frozen_string_literal: true

require_relative "../modules/bindings/module_adapter"

module Aethor
  module Pipeline
    module Pack
      # One resolved capability leaf from a selected profile.
      ResolvedCapability = Data.define(
        :id,
        :facet,
        :module_name,
        :provider_name,
        :version,
        :sizing,
      ) do
        # @return [Boolean] whether the leaf names a module or a provider
        def bound?
          !(module_name.to_s.empty? && provider_name.to_s.empty?)
        end

        # Key path of this leaf in the activation tree (+observability+ nests its facet).
        #
        # @return [Array<Symbol>]
        def activation_path
          return [id] unless id == :observability && facet

          facet == :tracing ? [:tracing] : [:observability, facet]
        end

        # @return [Array(Symbol, Resolution::ResourceLimits), nil] module key and validated limits
        def resource_entry
          name = module_name.to_s
          return if name.empty? || sizing.empty?

          Modules::Bindings::ModuleAdapter.validate_sizing(name, sizing)
          [name.to_sym, Modules::Bindings::ModuleAdapter.to_resource_limits(sizing)]
        end
      end
    end
  end
end
