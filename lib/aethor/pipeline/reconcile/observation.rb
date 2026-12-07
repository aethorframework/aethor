# frozen_string_literal: true

module Aethor
  module Pipeline
    module Reconcile
      # Provenanced observe transport for one ecosystem Resource identity.
      #
      # Modes in +details[:observation_mode]+ keep authority explicit:
      # +:state_membership+ (the identity is only listed) vs +:provider_presence+ (presence
      # verified by the owner of the identity). Details may carry fields of either mode;
      # consumers must read provenance keys, not treat Observation as a single source of truth.
      # Unavailable (+details[:available] = false+) must never invent CREATE.
      Observation = Data.define(:identity, :present, :matched, :details) do
        class << self
          # Membership only (not attribute verification).
          #
          # @return [Symbol]
          def state_membership_mode
            :state_membership
          end

          # Ownership-scoped presence mode.
          #
          # @return [Symbol]
          def provider_presence_mode
            :provider_presence
          end

          # @param attrs [Hash] +:identity+, +:present+, +:matched+, optional +:details+
          # @return [Observation]
          def build(**attrs)
            new(
              identity: attrs.fetch(:identity).to_s,
              present: attrs.fetch(:present),
              matched: attrs.fetch(:matched),
              details: attrs.fetch(:details, {}).freeze,
            )
          end
        end

        # @return [Boolean]
        def available?
          details.fetch(:available, true)
        end

        # @return [Boolean]
        def unavailable?
          !available?
        end

        # True when observe checked membership only (not attributes).
        #
        # @return [Boolean]
        def state_membership?
          details[:observation_mode] == self.class.state_membership_mode
        end

        # True when desired attributes are verified (not membership-only).
        # For +:provider_presence+, matched means ownership-verified existence.
        #
        # @return [Boolean]
        def attribute_converged?
          matched && !state_membership? && !unavailable?
        end

        # Operator-facing status for inspect.
        #
        # @return [String]
        def status
          return "unavailable" if unavailable?
          return state_membership_status if state_membership?
          return "converged" if matched
          return "absent" unless present

          "drifted"
        end

        # Action to converge on a desired digest: +:noop+ when matched or nothing is desired.
        #
        # @param desired [String, nil]
        # @return [Symbol]
        def change_action(desired:)
          return :noop if matched || desired.to_s.empty?

          present ? :update : :create
        end

        # Keyword args for Local inspect locale interpolation.
        #
        # @return [Hash]
        def inspect_attrs
          { identity:, status:, present:, matched: }
        end

        private

        def state_membership_status
          present ? "state_present" : "state_absent"
        end
      end
    end
  end
end
