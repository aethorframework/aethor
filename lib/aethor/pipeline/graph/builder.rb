# frozen_string_literal: true

require_relative "../resolution/engine"
require_relative "assembly"
require_relative "edge_contributors"
require_relative "node_contributors"

module Aethor
  module Pipeline
    module Graph
      # Transforms a {Resolution::ResolvedDefinition} into a {Graph}.
      class Builder
        class << self
          # @param definition [Resolution::ResolvedDefinition]
          # @return [Graph]
          def build(definition)
            new(definition).build
          end

          # @return [Graph]
          # @raise [Resolution::ResolutionError]
          def build_defaults
            build(Resolution::Engine.resolve_defaults)
          end
        end

        # @param definition [Resolution::ResolvedDefinition]
        def initialize(definition)
          @definition = definition
        end

        # @return [Graph]
        # @return [Graph]
        def build
          Assembly.assemble(
            definition,
            node_pipeline: NodeContributors::PIPELINE,
            edge_pipeline: EdgeContributors::PIPELINE,
          )
        end

        private

        attr_reader :definition
      end
    end
  end
end
