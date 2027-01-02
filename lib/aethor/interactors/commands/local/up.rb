# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/holds_workspace_lock"
require_relative "../../steps/reconcile/apply"
require_relative "../../steps/stack/start"

module Aethor
  module Interactors
    module Commands
      module Local
        # Starts applications in the local runtime (`aethor up`).
        #
        # Starting the whole stack also applies the reconcile plan (`aethor plan`),
        # so pending app migrations and image roll-outs run too. Both hold the
        # workspace's lock as one, so no other verb writes between them.
        class Up < Base
          include Interactors::Concerns::HoldsWorkspaceLock

          def call
            service = context.service
            holding_workspace(workspace_claims.start(service:)) do
              Steps::Stack::Start.call!(context)
              Steps::Reconcile::Apply.call!(context) unless service
            end
          end
        end
      end
    end
  end
end
