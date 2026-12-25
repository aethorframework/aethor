# frozen_string_literal: true

require_relative "../capability_registry"
require_relative "schema"

module Aethor
  module Pipeline
    module Resolution
      # Constants used by the capability resolution pipeline.
      module Schema
        # Resolution outcome statuses.
        module Statuses
          STATUS_RESOLVED = :resolved
          STATUS_OPTIONAL_ABSENT = :optional_absent
          STATUS_MISSING = :missing
        end

        include Statuses

        CAPABILITIES = %i[
          database
          cache
          messaging
          storage
          ingress
          gateway
          tls
          mail
          discovery
          observability
          tracing
        ].freeze

        CAPABILITY_MODULE_MAP = Pipeline::CapabilityRegistry::CAPABILITY_MODULES.freeze
        OBSERVABILITY_FACET_MODULES = Pipeline::CapabilityRegistry::OBSERVABILITY_MODULES.freeze
      end
    end
  end
end
