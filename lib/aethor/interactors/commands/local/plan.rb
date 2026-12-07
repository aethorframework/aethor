# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/reconcile_support"

module Aethor
  module Interactors
    module Commands
      module Local
        # Prints the reconcile plan for the local configuration (`aethor plan`):
        # the actions +aethor up+ would apply, or every resource with +-v+.
        class Plan < ::Aethor::Interactors::Base
          include Interactors::Concerns::ReconcileSupport

          SCOPE = "interactors.commands.local.plan"

          # @return [void]
          def call
            target = local_target!
            plan = build_plan!(target)
            announce(target, plan)
          end

          private

          def announce(target, plan)
            configuration = target.configuration
            profile = target.profile
            say_status(:plan, target.label, :green)
            return say translate(:no_resources, configuration:, profile:) if plan.presentation == :no_resources

            announce_entries(plan, configuration:, profile:)
          end

          # Lists the entries behind the summary, or every entry with +-v+.
          def announce_entries(plan, configuration:, profile:)
            entries = verbose? ? plan.entries : plan.summary_entries
            entries.each { |entry| say EntryLine.render(entry) }
            say summary_line(plan, configuration:, profile:)
          end

          def summary_line(plan, configuration:, profile:)
            case plan.presentation
            when :mutating
              translate(:summary, configuration:, profile:, count: plan.mutating_entries.size)
            when :unevaluated
              translate(:unevaluated, configuration:, profile:, count: plan.unavailable_entries.size)
            when :presence_only
              translate(:presence_only, configuration:, profile:, count: plan.state_membership_entries.size)
            else
              translate(:converged, configuration:, profile:)
            end
          end
        end
      end
    end
  end
end
