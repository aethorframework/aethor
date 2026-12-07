# frozen_string_literal: true

require_relative "../podman"
require_relative "../../../support/process_runner"
require_relative "../../../pipeline/runtime/result"

module Aethor
  module Adapters
    module Runtime
      class Podman
        # Availability probe for a reachable Podman engine (dependent of Podman CLI).
        class Engine
          SCOPE = "adapters.runtime.podman.engine"

          class << self
            # @return [Pipeline::Runtime::AvailabilityResult]
            def availability
              return Pipeline::Runtime::AvailabilityResult.ok if engine_available?

              Pipeline::Runtime::AvailabilityResult.unavailable(
                reason: :daemon_unavailable,
                message: I18n.t("#{SCOPE}.daemon_unavailable"),
                resolution: I18n.t("#{SCOPE}.daemon_resolution"),
              )
            end

            private

            def engine_available?
              Support::ProcessRunner.capture("podman", "info").success
            end
          end
        end
      end
    end
  end
end
