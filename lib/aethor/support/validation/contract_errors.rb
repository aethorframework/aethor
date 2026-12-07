# frozen_string_literal: true

module Aethor
  module Support
    module Validation
      # Formats dry-validation contract results into flat error message arrays.
      module ContractErrors
        class << self
          # @param result [Dry::Validation::Result]
          # @return [Array<String>]
          def format(result)
            return [] if result.success?

            MessageFlattener.new(result.errors(full: true).to_h).flatten
          end
        end

        # Prefix path while flattening nested dry-validation error trees.
        Path = Data.define(:prefix) do
          # @param key [Object]
          # @return [Path]
          def join(key)
            Path.new(prefix ? "#{prefix}.#{key}" : key.to_s)
          end
        end

        # Walks nested dry-validation error hashes into flat message arrays.
        class MessageFlattener
          # @param node [Object]
          def initialize(node)
            @node = node
          end

          # @return [Array<String>]
          def flatten(path = Path.new(nil))
            case node
            when Hash then flatten_hash(path)
            when Array then flatten_array(path)
            else []
            end
          end

          private

          attr_reader :node

          # @param path [Path]
          # @return [Array<String>]
          def flatten_hash(path)
            node.flat_map { |key, value| self.class.new(value).flatten(path.join(key)) }
          end

          # @param path [Path]
          # @return [Array<String>]
          def flatten_array(path)
            node.flat_map do |value|
              value.is_a?(String) ? [value] : self.class.new(value).flatten(path)
            end
          end
        end
      end
    end
  end
end
