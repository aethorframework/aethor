# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Reconcile
      # One ecosystem identity with an action + observation.
      #
      # +identity+ is ecosystem-owned. +action+ comes from runtime digests.
      # +observation+ transports provenanced evidence (modes in details).
      PlanEntry = Data.define(:identity, :action, :observation) do
        class << self
          # @param identity [String]
          # @param action [Symbol]
          # @param observation [Observation]
          # @return [PlanEntry]
          def build(identity:, action:, observation:)
            normalized = action.to_sym
            unless Schema::ACTIONS.include?(normalized)
              raise ArgumentError, "unknown reconcile action: #{action.inspect}"
            end

            new(identity: identity.to_s, action: normalized, observation:)
          end
        end

        # @return [Boolean]
        def mutating?
          Schema::MUTATING_ACTIONS.include?(action)
        end
      end
    end
  end
end
