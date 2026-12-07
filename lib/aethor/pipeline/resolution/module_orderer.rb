# frozen_string_literal: true

require "tsort"

require_relative "dependency_registry"

module Aethor
  module Pipeline
    module Resolution
      # Topologically sorts active modules using manifest dependencies resolved against capabilities.
      class ModuleOrderer
        include TSort

        class << self
          # @param modules [Array<String>]
          # @param capabilities [Array<ResolvedDefinition::ResolvedCapability>]
          # @return [Array<String>]
          def order(modules, capabilities:)
            new(modules, capabilities:).ordered_modules
          end
        end

        # @param modules [Array<String>]
        # @param capabilities [Array<ResolvedDefinition::ResolvedCapability>]
        def initialize(modules, capabilities:)
          @modules = modules.map(&:to_s).uniq.sort
          @capabilities = capabilities
        end

        # @return [Array<String>]
        def ordered_modules
          tsort
        end

        private

        attr_reader :modules, :capabilities

        # @yield [String]
        def tsort_each_node(&block)
          modules.each(&block)
        end

        # @param module_name [String]
        # @yield [String]
        def tsort_each_child(module_name, &block)
          DependencyRegistry.dependencies_for(module_name, capabilities: capabilities).each(&block)
        end
      end
    end
  end
end
