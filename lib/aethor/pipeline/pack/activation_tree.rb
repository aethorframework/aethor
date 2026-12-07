# frozen_string_literal: true

require_relative "capabilities"

module Aethor
  module Pipeline
    module Pack
      # Builds the capability activation tree: every bound pack leaf is switched on.
      class ActivationTree
        # @param capabilities [Array<ResolvedCapability>]
        def initialize(capabilities)
          @capabilities = capabilities
          @tree = {}
        end

        # @return [Capabilities]
        def build
          capabilities.select(&:bound?).each { |capability| record(capability.activation_path) }
          Capabilities.build(tree)
        end

        private

        attr_reader :capabilities, :tree

        def record(path)
          *parents, leaf = path
          parents.reduce(tree) { |node, key| node[key] ||= {} }[leaf] = { enabled: true }
        end
      end
    end
  end
end
