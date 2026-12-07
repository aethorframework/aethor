# frozen_string_literal: true

module Aethor
  module Support
    module Validation
      # Null-safe accessors for optional YAML facets used by platform Semantics.
      # Uses NilClass case branches instead of explicit +nil?+ checks.
      module OptionalFacet
        SCOPE = "support.validation.optional_facet"

        module_function

        # Yields +value+ when it is a Hash; returns [] when absent; type error otherwise.
        #
        # @param value [Object, nil]
        # @param label [String]
        # @yieldparam value [Hash]
        # @return [Array<String>]
        def mapping(value, label)
          case value
          when NilClass then []
          when Hash then yield(value)
          else
            [I18n.t("#{SCOPE}.must_be_mapping", label:)]
          end
        end

        # Yields +value+ when it is an Array; returns [] when absent; type error otherwise.
        #
        # @param value [Object, nil]
        # @param label [String]
        # @yieldparam value [Array]
        # @return [Array<String>]
        def list(value, label)
          case value
          when NilClass then []
          when Array then yield(value)
          else
            [I18n.t("#{SCOPE}.must_be_array", label:)]
          end
        end

        # Yields +value+ when present; returns [] when absent.
        #
        # @param value [Object, nil]
        # @yieldparam value [Object]
        # @return [Array<String>]
        def present(value)
          case value
          when NilClass then []
          else
            yield(value)
          end
        end

        # Maps an optional Hash facet into a value object; returns nil when absent.
        #
        # @param value [Object, nil]
        # @yieldparam value [Object]
        # @return [Object, nil]
        def map(value)
          case value
          when NilClass then nil
          else
            yield(value)
          end
        end
      end
    end
  end
end
