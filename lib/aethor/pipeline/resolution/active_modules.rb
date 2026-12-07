# frozen_string_literal: true

module Aethor
  module Pipeline
    module Resolution
      # Collects active module names from resolved capabilities.
      module ActiveModules
        module_function

        # @param capabilities [Array<ResolvedDefinition::ResolvedCapability>]
        # @return [Array<String>]
        def collect(capabilities)
          capabilities.flat_map(&:modules).uniq
        end
      end
    end
  end
end
