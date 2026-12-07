# frozen_string_literal: true

module Aethor
  module Support
    # Base interface for prerequisite checks.
    #
    # Each check receives a tool/service name and must implement `passes?`
    # to return `true` when the requirement is satisfied.
    class Check
      def initialize(name)
        @name = name
      end

      def passes?
        raise(NotImplementedError, "Subclasses must implement the #{__method__} method")
      end

      def label
        name
      end

      private

      attr_reader :name
    end
  end
end
