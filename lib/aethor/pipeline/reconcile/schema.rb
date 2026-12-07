# frozen_string_literal: true

module Aethor
  module Pipeline
    module Reconcile
      # Constants for the reconcile engine contract.
      module Schema
        # Plan action and status vocabularies.
        module Vocabulary
          ACTIONS = %i[create update replace noop delete].freeze
          MUTATING_ACTIONS = %i[create update replace delete].freeze

          RESOURCE_STATUSES = %i[pending succeeded failed].freeze
          APPLY_STATUSES = %i[pending in_progress succeeded failed].freeze
        end

        # Resource identity prefixes and patterns.
        module Identities
          LOCAL_STACK_IDENTITY = "runtime/local-stack"
          MIGRATE_IDENTITY_PREFIX = "migrate/"
          APP_IDENTITY_PREFIX = "app/"
        end

        include Vocabulary
        include Identities

        SCHEMA_VERSION = 1
        PINS_SCHEMA_VERSION = 1
        DB_PREPARE_COMMAND = %w[bin/rails db:prepare].freeze

        module_function

        # @param app_alias [String]
        # @return [String]
        def migrate_identity(app_alias)
          "#{MIGRATE_IDENTITY_PREFIX}#{app_alias}"
        end

        # @param app_alias [String]
        # @return [String]
        def app_identity(app_alias)
          "#{APP_IDENTITY_PREFIX}#{app_alias}"
        end
      end
    end
  end
end
