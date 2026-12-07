# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/apps_portal_link"
require_relative "../../concerns/discovery_gate"
require_relative "../../steps/reconcile/inspect"
require_relative "../../steps/stack/discover"
require_relative "../../steps/stack/status"

module Aethor
  module Interactors
    module Commands
      module Local
        # Displays local runtime status (`aethor status`).
        #
        # With +-v+ and no application, also prints the reconcile target and
        # observed resources, and the discovery catalog when discovery is enabled.
        class Status < Base
          include Interactors::Concerns::AppsPortalLink

          def call
            Steps::Stack::Status.call!(context)
            announce_apps_portal if portal_shown?
            return unless verbose? && !context.service

            Steps::Reconcile::Inspect.call!(context)
            Steps::Stack::Discover.call!(context) if Interactors::Concerns::DiscoveryGate.enabled?
          end

          private

          # The portal of the whole stack, when it is running.
          def portal_shown?
            !context.service && Pipeline::Runtime::PlatformStack.running?
          end
        end
      end
    end
  end
end
