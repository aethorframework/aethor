# frozen_string_literal: true

require_relative "../podman"
require_relative "../../../support/command_check"
require_relative "../../../pipeline/runtime/result"

module Aethor
  module Adapters
    module Runtime
      class Podman
        # Availability probe for podman-compose (dependent of Podman).
        class Compose
          SCOPE = "adapters.runtime.podman.compose"
          COMPOSE_COMMAND = "podman-compose"

          class << self
            # @return [Pipeline::Runtime::AvailabilityResult]
            def availability
              return Pipeline::Runtime::AvailabilityResult.ok if compose_available?

              Pipeline::Runtime::AvailabilityResult.unavailable(
                reason: :compose_unavailable,
                message: I18n.t("#{SCOPE}.unavailable"),
                resolution: I18n.t("#{SCOPE}.resolution"),
              )
            end

            private

            def compose_available?
              Aethor::Support::CommandCheck.new(COMPOSE_COMMAND).passes?
            end
          end
        end
      end
    end
  end
end
