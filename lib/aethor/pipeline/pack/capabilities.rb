# frozen_string_literal: true

module Aethor
  module Pipeline
    module Pack
      # Activation tree for resolved capability ON/OFF (pack profiles).
      class Capabilities
        attr_reader :tree

        # @param tree [Hash]
        def initialize(tree)
          @tree = deep_symbolize(tree).freeze
          freeze
        end

        class << self
          # @param entry [Hash]
          # @return [Boolean]
          def flag_enabled?(entry)
            entry.fetch(:enabled, true) != false
          end

          # @param raw [Hash, nil]
          # @return [Capabilities]
          def build(raw)
            new(Hash(raw))
          end

          # @param layers [Array<Capabilities, nil>]
          # @return [Capabilities]
          def merge(*layers)
            layers.reduce(nil) { |base, overlay| merge_pair(base, overlay) } || build({})
          end

          private

          # @param base [Capabilities, nil]
          # @param overlay [Capabilities, nil]
          # @return [Capabilities]
          def merge_pair(base, overlay)
            case overlay
            when NilClass then base || build({})
            else
              base ? base.merge(overlay) : overlay
            end
          end
        end

        # @param capability [Symbol, String]
        # @param facet [Symbol, String, nil]
        # @return [Boolean]
        def enabled?(capability, facet = nil)
          entry = tree[capability.to_sym]
          return false unless entry.is_a?(Hash)

          facet ? facet_enabled?(entry, facet) : self.class.flag_enabled?(entry)
        end

        # @param overlay [Capabilities]
        # @return [Capabilities]
        def merge(overlay)
          self.class.build(deep_merge(tree, overlay.tree))
        end

        private

        # @param entry [Hash]
        # @param facet [Symbol, String]
        # @return [Boolean]
        def facet_enabled?(entry, facet)
          facet_entry = entry[facet.to_sym]
          return false unless facet_entry.is_a?(Hash)

          self.class.flag_enabled?(facet_entry)
        end

        # @param value [Object]
        # @return [Object]
        def deep_symbolize(value)
          case value
          when Hash
            value.each_with_object({}) { |(key, child), memo| memo[key.to_sym] = deep_symbolize(child) }
          else
            value
          end
        end

        # @param base [Hash]
        # @param overlay [Hash]
        # @return [Hash]
        def deep_merge(base, overlay)
          base.merge(overlay) { |_key, existing, value| merged_value(existing, value) }
        end

        # @param existing [Object]
        # @param value [Object]
        # @return [Object]
        def merged_value(existing, value)
          return deep_merge(existing, value) if existing.is_a?(Hash) && value.is_a?(Hash)

          value
        end
      end
    end
  end
end
