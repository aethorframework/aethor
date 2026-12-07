# frozen_string_literal: true

module Aethor
  module Pipeline
    module Reconcile
      # Operator-facing ordered view of ecosystem proposed work.
      #
      # +empty?+ means no mutating actions (Reconciler skip/resume contract).
      # Presentation helpers distinguish inventory empty, unavailable observe,
      # state-membership-only observe, and attribute-converged NOOP — do not
      # conflate those with +empty?+.
      Plan = Data.define(:entries) do
        PRESENTATION = {
          no_resources: :no_resources,
          mutating: :mutating,
          unevaluated: :unevaluated,
          presence_only: :presence_only,
          converged: :converged,
        }.freeze

        class << self
          # @param entries [Array<PlanEntry>]
          # @return [Plan]
          def build(entries:)
            new(entries: Array(entries).freeze)
          end
        end

        # @return [Array<PlanEntry>]
        def mutating_entries
          entries.select(&:mutating?)
        end

        # True when no mutating actions remain (second successful apply).
        #
        # @return [Boolean]
        def empty?
          mutating_entries.empty?
        end

        # @return [Boolean]
        def inventory_empty?
          entries.empty?
        end

        # @return [Array<PlanEntry>]
        def unavailable_entries
          entries.select { |entry| entry.observation.unavailable? }
        end

        # @return [Boolean]
        def unavailable?
          unavailable_entries.any?
        end

        # @return [Array<PlanEntry>]
        def state_membership_entries
          entries.select { |entry| entry.observation.state_membership? }
        end

        # @return [Boolean]
        def presence_only?
          state_membership_entries.any?
        end

        # Non-empty inventory, no changes, every observation attribute-converged.
        #
        # State-membership-only observe is never attribute convergence.
        #
        # @return [Boolean]
        def converged?
          !inventory_empty? &&
            empty? &&
            !unavailable? &&
            !presence_only? &&
            entries.all? { |entry| entry.observation.attribute_converged? }
        end

        # Operator-facing plan/diff branch key.
        #
        # @return [Symbol] one of {PRESENTATION} values
        # The entries behind {#presentation}: what would change, or what could not be
        # evaluated; none when converged.
        #
        # @return [Array<PlanEntry>]
        def summary_entries
          case presentation
          when :mutating then mutating_entries
          when :unevaluated then unavailable_entries
          when :presence_only then state_membership_entries
          else []
          end
        end

        def presentation
          return PRESENTATION[:no_resources] if inventory_empty?
          return PRESENTATION[:mutating] if mutating_entries.any?
          return PRESENTATION[:unevaluated] if unavailable?
          return PRESENTATION[:presence_only] if presence_only?

          PRESENTATION[:converged]
        end
      end
    end
  end
end
