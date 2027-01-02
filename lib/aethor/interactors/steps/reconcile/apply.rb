# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/reconcile/engine"
require_relative "../../../pipeline/reconcile/errors"
require_relative "../../concerns/holds_workspace_lock"
require_relative "../../concerns/reconcile_support"

module Aethor
  module Interactors
    module Steps
      module Reconcile
        # Applies the reconcile plan of the local configuration (what +aethor plan+
        # shows). Run by +aethor up+ after the stack starts; quiet when there is
        # nothing to apply unless +-v+ is set.
        class Apply < ::Aethor::Interactors::Base
          include Interactors::Concerns::ReconcileSupport
          include Interactors::Concerns::HoldsWorkspaceLock

          SCOPE = "interactors.steps.reconcile.apply"

          # @return [void]
          def call
            target = local_target!
            holding_workspace(workspace_claims.start) { announce(target, TargetResources.apply(target)) }
          rescue Pipeline::Reconcile::Error => error
            context.fail!(error: error.message)
          end

          private

          def announce(target, plan)
            return if plan.empty? && !verbose?

            say_status(:apply, target.label, :green)
            say apply_summary(target, plan)
          end

          def apply_summary(target, plan)
            attrs = { configuration: target.configuration, profile: target.profile }
            return translate(:noop, **attrs) if plan.empty?

            translate(:applied, **attrs, count: plan.mutating_entries.size)
          end
        end
      end
    end
  end
end
