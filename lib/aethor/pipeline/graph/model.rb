# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Graph
      # A typed vertex in the platform graph.
      Node = Data.define(:id, :kind, :payload) do
        class << self
          # @param kind [Symbol]
          # @param name [String, Symbol]
          # @return [String]
          def id_for(kind, name)
            prefix = Schema::ID_PREFIXES.fetch(kind)
            "#{prefix}:#{name}"
          end
        end
      end

      # A directed relationship between two graph nodes.
      Edge = Data.define(:from_id, :to_id, :kind)
    end
  end
end
