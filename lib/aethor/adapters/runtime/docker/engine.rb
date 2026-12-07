# frozen_string_literal: true

require_relative "../docker"
require_relative "../../../support/host_os"
require_relative "../../../support/process_runner"
require_relative "../../../pipeline/runtime/result"

module Aethor
  module Adapters
    module Runtime
      class Docker
        # Availability probe for a reachable Docker engine (dependent of Docker CLI).
        class Engine
          SCOPE = "adapters.runtime.docker.engine"
          PERMISSION_DENIED = /permission denied/i

          class << self
            # @return [Pipeline::Runtime::AvailabilityResult]
            def availability
              result = Support::ProcessRunner.capture("docker", "info")
              return Pipeline::Runtime::AvailabilityResult.ok if result.success

              reason = classify_failure(result)
              Pipeline::Runtime::AvailabilityResult.unavailable(
                reason: reason,
                message: I18n.t("#{SCOPE}.#{reason}"),
                resolution: I18n.t("#{SCOPE}.#{reason}_resolution.#{resolution_os_key}"),
              )
            end

            private

            def classify_failure(result)
              text = "#{result.stderr}#{result.stdout}"
              return :daemon_permission_denied if text.match?(PERMISSION_DENIED)

              :daemon_unavailable
            end

            def resolution_os_key
              Support::HostOs.os_key == :macos ? :macos : :linux
            end
          end
        end
      end
    end
  end
end
