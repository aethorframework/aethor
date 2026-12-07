# frozen_string_literal: true

require_relative "contract"
require_relative "semantics"
require_relative "../../support/validation/contract_errors"

module Aethor
  module Pipeline
    module Modules
      # Validates module manifests via dry-validation plus Aethor semantics.
      class Validator
        SCOPE = "pipeline.modules.validator"

        class << self
          # @param raw [Hash]
          # @param opts [Hash] +:root+ (String)
          # @return [Array<String>]
          def validate(raw, **opts)
            new(raw, **opts).validate
          end

          # @param raw [Hash]
          # @param opts [Hash] +:root+ (String)
          # @return [Boolean]
          def valid?(raw, **opts)
            validate(raw, **opts).empty?
          end
        end

        # @param raw [Object]
        # @param root [String]
        def initialize(raw, root: Schema::MODULES_ROOT)
          @raw = raw
          @root = root
        end

        # @return [Array<String>]
        def validate
          return [I18n.t("#{SCOPE}.must_be_mapping")] unless raw.is_a?(Hash)

          Support::Validation::ContractErrors.format(Contract.new.call(raw)) + Semantics.validate(raw, root:)
        end

        private

        attr_reader :raw, :root
      end
    end
  end
end
