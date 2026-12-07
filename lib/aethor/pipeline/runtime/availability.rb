# frozen_string_literal: true

require_relative "../../support/command_check"
require_relative "result"

module Aethor
  module Pipeline
    module Runtime
      # Class-level CLI availability probes for runtime adapters (ISP: availability).
      module Availability
        SCOPE = "pipeline.runtime.availability"

        # @return [AvailabilityResult]
        def local_availability
          return AvailabilityResult.ok if cli_available?

          AvailabilityResult.unavailable(
            reason: :cli_missing,
            message: I18n.t("#{SCOPE}.cli_missing", cli_name: cli_name),
            resolution: I18n.t("#{SCOPE}.cli_missing_resolution", cli_name: cli_name),
          )
        end

        # @return [Boolean]
        def available?
          availability.available?
        end

        private

        def cli_available?
          Aethor::Support::CommandCheck.new(cli_name).passes?
        end
      end
    end
  end
end
