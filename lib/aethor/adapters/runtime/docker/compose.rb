# frozen_string_literal: true

require_relative "../docker"
require_relative "../../../support/command_check"
require_relative "../../../support/host_os"
require_relative "../../../support/process_runner"
require_relative "../../../pipeline/runtime/result"

module Aethor
  module Adapters
    module Runtime
      class Docker
        # Availability probe for the Docker Compose V2 plugin (dependent of Docker).
        class Compose
          SCOPE = "adapters.runtime.docker.compose"
          STANDALONE_COMPOSE = "docker-compose"

          class << self
            # @return [Pipeline::Runtime::AvailabilityResult]
            def availability
              return Pipeline::Runtime::AvailabilityResult.ok if plugin_available?

              Pipeline::Runtime::AvailabilityResult.unavailable(
                reason: :compose_unavailable,
                message: I18n.t("#{SCOPE}.unavailable"),
                resolution: plugin_resolution,
              )
            end

            private

            def plugin_available?
              Support::ProcessRunner.capture("docker", "compose", "version").success
            end

            def plugin_resolution
              key = standalone_compose_available? ? "plugin_resolution" : "install_resolution"
              I18n.t("#{SCOPE}.#{key}.#{resolution_os_key}")
            end

            def resolution_os_key
              Support::HostOs.os_key == :macos ? :macos : :linux
            end

            def standalone_compose_available?
              Aethor::Support::CommandCheck.new(STANDALONE_COMPOSE).passes?
            end
          end
        end
      end
    end
  end
end
