# frozen_string_literal: true

require_relative "../../runtime/platform_stack"
require_relative "../next_step"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Finds the containers of the stack that are on a network that no longer exists, or not on the
        # network of the stack, as after a rename of the workspace in the middle of a start. A start reuses
        # them and fails, so they have to be removed. Without a reachable runtime there is nothing to find.
        class DetachedContainers
          SCOPE = "pipeline.doctor.checks.detached_containers"

          class << self
            # @return [Symbol]
            def id
              :detached_containers
            end

            # @return [Symbol]
            def section = :containers

            # @return [Finding]
            def call
              names = ::Aethor::Pipeline::Runtime::PlatformStack.detached_containers
              return Base.ok(id, I18n.t("#{SCOPE}.ok")) if names.empty?

              Base.error(id, I18n.t("#{SCOPE}.found", names: names.join(", ")), next_steps)
            end

            private

            # @return [Array<NextStep>]
            def next_steps
              %i[remove start].map do |step|
                NextStep.new(action: I18n.t("#{SCOPE}.#{step}.action"), purpose: I18n.t("#{SCOPE}.#{step}.purpose"))
              end
            end
          end
        end
      end
    end
  end
end
