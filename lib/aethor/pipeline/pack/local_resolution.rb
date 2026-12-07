# frozen_string_literal: true

module Aethor
  module Pipeline
    module Pack
      # Builds a {Resolved} for a Local configuration by flattening the selected profile.
      class LocalResolution
        # @param request [Resolved::Request]
        def initialize(request)
          @request = request
          @document = request.configuration_document
        end

        # @return [Resolved]
        def to_resolved
          Resolved.new(context:, surface:, graph:)
        end

        private

        attr_reader :request, :document

        def context
          Resolved::Context.new(
            workspace_name: request.workspace.metadata.name,
            configuration_name: request.configuration_name,
            profile_name: request.profile_name,
          )
        end

        def surface
          Resolved::Surface.new(
            runtime: document.runtime,
            network: document.network,
            repositories: request.workspace.repositories,
          )
        end

        def graph
          bindings = Resolved.flatten_bindings(document.profile(request.profile_name))
          Resolved::Graph.new(
            capabilities: bindings.map { |binding| Resolved.capability_from(binding) },
            modules: bindings.filter_map(&:module_name).uniq,
          )
        end
      end
    end
  end
end
