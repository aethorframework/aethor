# frozen_string_literal: true

require_relative "artifact"
require_relative "render_request"

module Aethor
  module Pipeline
    module Rendering
      # Contract for stateless platform graph renderers.
      class Renderer
        class << self
          # @return [Symbol]
          def renderer_id
            raise NotImplementedError
          end

          # @param request [RenderRequest]
          # @return [Artifact]
          def render(request)
            new(request).render
          end
        end

        # @param request [RenderRequest]
        def initialize(request)
          @module_binding = request.module_binding
          @output = request.output
          @tls = request.tls
        end

        protected

        attr_reader :module_binding, :output, :tls

        alias binding module_binding

        # @return [Artifact]
        def render
          raise NotImplementedError
        end
      end
    end
  end
end
