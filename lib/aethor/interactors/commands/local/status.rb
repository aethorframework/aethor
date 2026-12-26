# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/apps_portal_link"
require_relative "../../concerns/discovery_gate"
require_relative "../../steps/reconcile/inspect"
require_relative "../../steps/stack/discover"
require_relative "../../steps/stack/status"
require_relative "../../steps/targets/summary"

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
            whole_stack unless context.service
          end

          private

          # What only the status of the whole stack prints: the extensions' targets, the portal while the stack
          # runs, and with +-v+ the observed resources and the discovery catalog.
          def whole_stack
            Steps::Targets::Summary.call!(context)
            announce_apps_portal if Pipeline::Runtime::PlatformStack.running?
            return unless verbose?

            Steps::Reconcile::Inspect.call!(context)
            Steps::Stack::Discover.call!(context) if Interactors::Concerns::DiscoveryGate.enabled?
          end
        end
      end
    end
  end
end
