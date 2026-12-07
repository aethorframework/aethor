# frozen_string_literal: true

require_relative "../../base"
require_relative "../../steps/reconcile/apply"
require_relative "../../steps/stack/start"

module Aethor
  module Interactors
    module Commands
      module Local
        # Starts applications in the local runtime (`aethor up`).
        #
        # Starting the whole stack also applies the reconcile plan (`aethor plan`),
        # so pending app migrations and image roll-outs run too.
        class Up < Base
          def call
            Steps::Stack::Start.call!(context)
            Steps::Reconcile::Apply.call!(context) unless context.service
          end
        end
      end
    end
  end
end
