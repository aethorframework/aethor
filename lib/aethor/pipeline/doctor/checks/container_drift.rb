# frozen_string_literal: true

require_relative "../../runtime/platform_stack/container_drift"
require_relative "../next_step"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Finds the containers of the stack that run an older configuration than the rendered Compose file gives them
        # ({Runtime::PlatformStack::ContainerDrift}): +aethor up+ creates them again. A runtime that cannot say the
        # hashes of the file has nothing to find.
        class ContainerDrift
          SCOPE = "pipeline.doctor.checks.container_drift"

          class << self
            # @return [Symbol]
            def id
              :container_drift
            end

            # @return [Symbol]
            def section = :containers

            # @return [Finding]
            def call
              services = ::Aethor::Pipeline::Runtime::PlatformStack::ContainerDrift.of_platform_stack
              return Base.ok(id, I18n.t("#{SCOPE}.ok")) if services.empty?

              Base.warning(id, I18n.t("#{SCOPE}.found", services: services.join(", ")), next_step)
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
