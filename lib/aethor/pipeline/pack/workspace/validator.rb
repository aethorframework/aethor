# frozen_string_literal: true

require_relative "contract"
require_relative "semantics"
require_relative "../../../support/validation/contract_errors"

module Aethor
  module Pipeline
    module Pack
      module Workspace
        # Validates workspace configuration via dry-validation plus Aethor semantics.
        class Validator
          SCOPE = "pipeline.pack.workspace.validator"

          class << self
            # @param raw [Hash]
            # @return [Array<String>] validation error messages (empty when valid)
            def validate(raw)
              new(raw).validate
            end

            # @param raw [Hash]
            # @return [Boolean]
            def valid?(raw)
              validate(raw).empty?
            end
          end

          # @param raw [Object]
          def initialize(raw)
            @raw = raw
          end

          # @return [Array<String>]
          def validate
            return [I18n.t("#{SCOPE}.must_be_mapping")] unless raw.is_a?(Hash)

            Support::Validation::ContractErrors.format(Contract.new.call(raw)) + Semantics.validate(raw)
          end

          private

          attr_reader :raw
        end
      end
    end
  end
end
