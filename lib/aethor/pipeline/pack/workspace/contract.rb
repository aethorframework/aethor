# frozen_string_literal: true

require "dry/validation"

require_relative "schema"
require_relative "service_schema"

module Aethor
  module Pipeline
    module Pack
      module Workspace
        # Structural contract for workspace YAML (dry-schema via dry-validation).
        class Contract < Dry::Validation::Contract
          EMPTY_CONTEXT = {}.freeze

          config.validate_keys = true

          schema do
            required(:apiVersion).filled(:string, eql?: Schema::API_VERSION)
            required(:kind).filled(:string, eql?: Schema::KIND)

            required(:metadata).hash do
              required(:name).filled(:string)
              optional(:displayName).maybe(:string)
              optional(:description).maybe(:string)
            end

            required(:services).filled
          end

          rule(:services) do
            ServiceSchema.errors(_context[:services]).each { |message| base.failure(message) }
          end

          # Hides the dynamic service map from the envelope's key validator and hands it to
          # the `services` rule through the rule context instead.
          # @param input [Hash]
          # @param context [Hash]
          # @return [Dry::Validation::Result]
          def call(input, context = EMPTY_CONTEXT)
            masked, rule_context = ServiceSchema.mask(input, context)
            super(masked, rule_context)
          end
        end
      end
    end
  end
end
