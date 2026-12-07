# frozen_string_literal: true

require_relative "capability_dependency_resolver"

module Aethor
  module Pipeline
    module Resolution
      # Expands module manifest dependencies into concrete module names for ordering and graph edges.
      class DependencyRegistry
        class << self
          # @param module_name [String]
          # @param capabilities [Array<ResolvedDefinition::ResolvedCapability>]
          # @param registry [Modules::Registry]
          # @return [Array<String>]
          def dependencies_for(module_name, capabilities:, registry: Modules::Registry.load)
            deps = registry.find(module_name)&.dependencies
            return [] unless deps

            expand_dependencies(deps, capabilities)
          end

          # @param deps [Modules::Document::Dependencies]
          # @param capabilities [Array<ResolvedDefinition::ResolvedCapability>]
          # @return [Array<String>]
          def expand_dependencies(deps, capabilities)
            capability_modules = Array(deps.capabilities).flat_map do |token|
              CapabilityDependencyResolver.modules_for(token, capabilities)
            end

            (capability_modules + Array(deps.modules)).map(&:to_s).uniq.sort
          end
          private :expand_dependencies
        end
      end
    end
  end
end
