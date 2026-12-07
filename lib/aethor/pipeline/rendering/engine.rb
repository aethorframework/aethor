# frozen_string_literal: true

require_relative "../graph/builder"
require_relative "../graph/validator"
require_relative "../modules/registry"
require_relative "../modules/binder"
require_relative "../networking/engine"
require_relative "../observability/engine"
require_relative "errors"
require_relative "registry"
require_relative "render_request"
require_relative "renderers/compose_renderer"

module Aethor
  module Pipeline
    module Rendering
      # Orchestrates graph validation, module binding, and rendering.
      class Engine
        class << self
          # @param renderer_id [Symbol]
          # @param output [String, Pathname, nil]
          # @param tls [Networking::TlsMode, Symbol] +:skip+, +:provision+ or +:trust+
          # @return [Artifact]
          def render_defaults(
            renderer_id: Schema::RENDERER_DOCKER_COMPOSE,
            output: nil,
            tls: Networking::TlsMode::PROVISION
          )
            graph = Graph::Builder.build_defaults
            module_binding = bind_modules(graph)
            Registry.render(renderer_id, RenderRequest.build(module_binding:, output:, tls:))
          end

          # @param renderer_id [Symbol]
          # @param module_binding [Modules::Binder::Binding]
          # @param output [String, Pathname, nil]
          # @return [Artifact]
          def render(renderer_id:, module_binding:, output: nil)
            validate_pipeline(module_binding.graph)
            Registry.render(renderer_id, RenderRequest.build(module_binding:, output:))
          end

          private

          # @param graph [Graph::Graph]
          # @return [Modules::Binder::Binding]
          # @raise [RenderError]
          def bind_modules(graph)
            validate_pipeline(graph)
            registry = Modules::Registry.load
            Modules::Binder.bind(graph:, registry:)
          end

          # @param graph [Graph::Graph]
          # @return [void]
          # @raise [RenderError]
          def validate_pipeline(graph)
            errors = Graph::Validator.validate(graph)
            raise RenderError, errors unless errors.empty?

            Networking::Engine.validate(graph)
            Observability::Engine.validate(graph)
          end
        end
      end
    end
  end
end
