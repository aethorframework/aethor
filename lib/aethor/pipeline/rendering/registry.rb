# frozen_string_literal: true

require_relative "renderer"
require_relative "renderers/compose_renderer"

module Aethor
  module Pipeline
    module Rendering
      # Registry of platform renderers.
      class Registry
        class << self
          # @return [Registry]
          def default
            DEFAULT
          end

          # @param renderer_class [Class]
          # @return [void]
          def register(renderer_class)
            default.register(renderer_class)
          end

          # @param renderer_id [Symbol]
          # @return [Class, nil]
          def fetch(renderer_id)
            default.fetch(renderer_id)
          end

          # @param renderer_id [Symbol]
          # @param request [RenderRequest]
          # @return [Artifact]
          def render(renderer_id, request)
            default.render(renderer_id, request)
          end
        end

        # @param renderers [Hash{Symbol => Class}]
        def initialize(renderers = {})
          @renderers = renderers
        end

        # @param renderer_class [Class]
        # @return [void]
        def register(renderer_class)
          renderers[renderer_class.renderer_id] = renderer_class
        end

        # @param renderer_id [Symbol]
        # @return [Class, nil]
        def fetch(renderer_id)
          renderers[renderer_id.to_sym]
        end

        # @param renderer_id [Symbol]
        # @param request [RenderRequest]
        # @return [Artifact]
        def render(renderer_id, request)
          renderer_class = fetch(renderer_id)
          raise RenderError, ["unknown renderer #{renderer_id}"] unless renderer_class

          renderer_class.render(request)
        end

        private

        attr_reader :renderers
      end

      Registry::DEFAULT = Registry.new.tap do |registry|
        registry.register(Renderers::ComposeRenderer)
      end
    end
  end
end
