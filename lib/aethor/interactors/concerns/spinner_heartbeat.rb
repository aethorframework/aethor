# frozen_string_literal: true

require_relative "../../support/kit"
require_relative "../../support/verbosity"

module Aethor
  module Interactors
    module Concerns
      # Wraps opaque stack work in {AethorKit::Spinner::Heartbeat} unless verbose.
      #
      # Heartbeat pauses the spinner and runs the bouncing bolt bar.
      module SpinnerHeartbeat
        private

        # @param spinner [AethorKit::Spinner::Session]
        # @param label [String]
        # @yield
        # @return [Object] block result
        def with_spinner_heartbeat(spinner, label, &block)
          return yield if skip_heartbeat?

          AethorKit::Spinner::Heartbeat.around(spinner, label, &block)
        end

        # @return [Boolean]
        def skip_heartbeat?
          verbose? || Support::Verbosity.enabled?
        end
      end
    end
  end
end
