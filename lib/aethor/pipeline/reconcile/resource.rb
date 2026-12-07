# frozen_string_literal: true

module Aethor
  module Pipeline
    module Reconcile
      # Contract for a reconcileable unit (observe → diff → reconcile).
      class Resource
        # @return [String]
        def identity
          raise NotImplementedError, "#{self.class}#identity"
        end

        # @return [Array<String>]
        def dependencies
          []
        end

        # @return [Observation]
        def observe
          raise NotImplementedError, "#{self.class}#observe"
        end

        # @param observation [Observation]
        # @return [Symbol] one of {Schema::ACTIONS}
        def diff(_observation)
          raise NotImplementedError, "#{self.class}#diff"
        end

        # @param action [Symbol]
        # @return [Symbol] outcome (`:noop`, `:created`, `:updated`, …)
        def reconcile(_action)
          raise NotImplementedError, "#{self.class}#reconcile"
        end
      end
    end
  end
end
