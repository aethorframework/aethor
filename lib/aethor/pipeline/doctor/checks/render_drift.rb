# frozen_string_literal: true

require_relative "../../runtime/discovery"
require_relative "../../runtime/render_inputs"
require_relative "../next_step"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Finds a render of the stack that is behind what it is made from ({Runtime::RenderInputs}): an input moved
        # since +aethor up+ rendered it. A stack not rendered yet, or rendered by an earlier aethor, has nothing to
        # find.
        class RenderDrift
          SCOPE = "pipeline.doctor.checks.render_drift"

          class << self
            # @return [Symbol]
            def id
              :render_drift
            end

            # @return [Symbol]
            def section = :containers

            # @return [Finding]
            def call
              path = ::Aethor::Pipeline::Runtime::Discovery.default_compose_path
              moved = path.file? ? ::Aethor::Pipeline::Runtime::RenderInputs.changed(path) : []
              return Base.ok(id, I18n.t("#{SCOPE}.ok")) if moved.empty?

              Base.warning(id, I18n.t("#{SCOPE}.found", inputs: moved.join(", ")), next_step)
            end

            private

            # @return [NextStep]
            def next_step
              NextStep.new(action: I18n.t("#{SCOPE}.fix.action"), purpose: I18n.t("#{SCOPE}.fix.purpose"))
            end
          end
        end
      end
    end
  end
end
