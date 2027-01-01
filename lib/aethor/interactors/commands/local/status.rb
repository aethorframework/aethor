# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/discovery_gate"
require_relative "../../steps/reconcile/inspect"
require_relative "../../steps/stack/discover"
require_relative "../../steps/stack/frame"
require_relative "../../steps/stack/status"

module Aethor
  module Interactors
    module Commands
      module Local
        # Displays local runtime status (`aethor status`): the frame of the workspace ({Steps::Stack::Frame}), or the
        # table of one service.
        #
        # With +-v+ and no application, also prints the reconcile target and
        # observed resources, and the discovery catalog when discovery is enabled.
        class Status < Base
          def call
            return Steps::Stack::Status.call!(context) if context.service

            whole_stack
          end

          private

          # The frame, and with +-v+ the observed resources and the discovery catalog.
          def whole_stack
            Steps::Stack::Frame.call!(context)
            return unless verbose?

            Steps::Reconcile::Inspect.call!(context)
            Steps::Stack::Discover.call!(context) if Interactors::Concerns::DiscoveryGate.enabled?
          end
        end
      end
    end
  end
end
