# frozen_string_literal: true

require_relative "../../support/validation/contract_errors"
require_relative "configuration_semantics"
require_relative "local_configuration_contract"

module Aethor
  module Pipeline
    module Pack
      # Validates +local.yml+ via dry-validation plus pack semantics.
      class ConfigurationValidator
        class << self
          # @param raw [Object]
          # @return [Array<String>]
          def validate(raw)
            return ["configuration document must be a mapping"] unless raw.is_a?(Hash)

            Support::Validation::ContractErrors
              .format(LocalConfigurationContract.new.call(raw)) +
              ConfigurationSemantics.validate(raw)
          end
        end
      end
    end
  end
end
