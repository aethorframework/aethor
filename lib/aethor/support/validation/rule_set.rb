# frozen_string_literal: true

module Aethor
  module Support
    module Validation
      # Ordered composite of semantic validation callables (Composite pattern).
      class RuleSet
        # @param rules [Array<#call>]
        def initialize(*rules)
          @rules = rules.freeze
        end

        # @param raw [Object]
        # @return [Array<String>]
        def call(raw)
          @rules.flat_map { |rule| rule.call(raw) }
        end
      end
    end
  end
end
