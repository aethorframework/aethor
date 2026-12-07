# frozen_string_literal: true

require_relative "../../runtime/platform_stack"
require_relative "../errors"
require_relative "../observation"
require_relative "../resource"
require_relative "../schema"

module Aethor
  module Pipeline
    module Reconcile
      module Resources
        # Ordered migrate step for a local dockerized app (`db:prepare` via compose exec).
        #
        # Depends on {LocalStack}; {AppWorkload} depends on this identity so plans list
        # migrate before app rollout.
        class AppMigrate < Resource
          NOOP_OUTCOME = { noop: :noop }.freeze

          # @param app_alias [String]
          # @param pins [Pins::Store::Effective]
          # @param store [Pins::Store]
          # @param stack [Class]
          def initialize(app_alias:, pins:, store:, stack: Pipeline::Runtime::PlatformStack)
            super()
            @app_alias = app_alias.to_s
            @pins = pins
            @store = store
            @stack = stack
          end

          # @return [String]
          def identity
            Schema.migrate_identity(@app_alias)
          end

          # @return [Array<String>]
          def dependencies
            [Schema::LOCAL_STACK_IDENTITY]
          end

          # @return [Observation]
          def observe
            desired = desired_digest
            migrated = @pins.applied.app(@app_alias)&.migrated_digest
            Observation.build(
              identity:,
              present: !migrated.to_s.empty?,
              matched: !desired.to_s.empty? && migrated == desired,
              details: { app: @app_alias, desired_digest: desired, migrated_digest: migrated },
            )
          end

          # @param observation [Observation]
          # @return [Symbol]
          def diff(observation)
            observation.change_action(desired: desired_digest)
          end

          # @param action [Symbol]
          # @return [Symbol]
          def reconcile(action)
            NOOP_OUTCOME.fetch(action) { migrate }
          end

          private

          def migrate
            run_prepare
            stamp_migrated
            :updated
          end

          def desired_digest
            @pins.app_digest(@app_alias)
          end

          def run_prepare
            raise Error, ["runtime unavailable for #{identity}"] unless @stack.available?
            raise Error, ["stack not running for #{identity}"] unless @stack.running?

            result = @stack.exec(service: @app_alias, command: Schema::DB_PREPARE_COMMAND)
            return if result == :ok

            raise Error, ["migrate failed for #{@app_alias} (#{result})"]
          end

          def stamp_migrated
            previous = @store.load_applied
            applied = previous.with_app(
              @app_alias,
              digest: previous.app(@app_alias)&.digest,
              migrated_digest: desired_digest,
            )
            @store.save_applied(applied)
            @pins = @store.merge
          end
        end
      end
    end
  end
end
