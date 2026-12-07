# frozen_string_literal: true

require_relative "binding_validation"
require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # One capability (or observability facet) binding from a configuration profile.
      class Binding
        # Module or managed provider target for a capability leaf.
        Target = Data.define(:module_name, :provider_name, :version)
        # Identity of the capability leaf inside a profile.
        Address = Data.define(:capability_id, :facet)

        attr_reader :address, :target, :sizing

        # @param address [Address]
        # @param target [Target]
        # @param sizing [Hash{Symbol => Object}]
        def initialize(address:, target:, sizing: {})
          @address = address
          @target = target
          @sizing = sizing.freeze
          freeze
        end

        # @return [Symbol]
        def capability_id = address.capability_id

        # @return [Symbol, nil]
        def facet = address.facet

        # @return [String, nil]
        def module_name = target.module_name

        # @return [String, nil]
        def provider_name = target.provider_name

        # @return [String, nil]
        def version = target.version

        # @return [Boolean]
        def placeholder?
          Schema.placeholder?(module_name) || Schema.placeholder?(provider_name)
        end

        class << self
          # @param capability_id [Symbol]
          # @param raw [Hash]
          # @param facet [Symbol, nil]
          # @return [Binding]
          # @raise [ValidationError]
          def build(capability_id, raw, facet: nil)
            errors = validate_raw(raw)
            raise ValidationError, errors unless errors.empty?

            new(
              address: Address.new(capability_id: capability_id.to_sym, facet: facet&.to_sym),
              target: build_target(raw),
              sizing: extract_sizing(raw),
            )
          end

          # @param raw [Object]
          # @return [Array<String>]
          def validate_raw(raw)
            BindingValidation.errors(raw)
          end

          private

          def build_target(raw)
            Target.new(
              module_name: raw[:module]&.to_s,
              provider_name: raw[:provider]&.to_s,
              version: raw[:version]&.to_s,
            )
          end

          def extract_sizing(raw)
            raw.each_with_object({}) do |(key, value), memo|
              symbol = key.to_sym
              next if Schema::RESERVED_BINDING_KEYS.include?(symbol)

              memo[symbol] = value
            end
          end
        end
      end
    end
  end
end
