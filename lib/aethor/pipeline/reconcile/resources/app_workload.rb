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
        # Local app workload resource; pin digest is desired image identity.
        #
        # Observe uses the running Compose image identity (not the applied stamp).
        # Reconcile rebuilds the Compose service, re-observes, and stamps applied only
        # after verify. Depends on {AppMigrate} so plans order migrate before workload.
        class AppWorkload < Resource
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
            Schema.app_identity(@app_alias)
          end

          # @return [Array<String>]
          def dependencies
            [Schema.migrate_identity(@app_alias)]
          end

          # @return [Observation]
          def observe
            desired = desired_digest
            current = runtime_digest
            Observation.build(
              identity:,
              present: !current.to_s.empty?,
              matched: !desired.to_s.empty? && current == desired,
              details: { app: @app_alias, desired_digest: desired, image_digest: current },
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
            NOOP_OUTCOME.fetch(action) { roll_out }
          end

          private

          def roll_out
            rebuild
            verify_matched
            stamp_applied
            :updated
          end

          def desired_digest
            @pins.app_digest(@app_alias)
          end

          def runtime_digest
            @stack.service_image_digest(service: @app_alias)
          end

          def rebuild
            raise Error, ["runtime unavailable for #{identity}"] unless @stack.available?

            result = @stack.rebuild(service: @app_alias)
            return if result == :rebuilt

            raise Error, ["app rebuild failed for #{@app_alias} (#{result})"]
          end

          def verify_matched
            return if observe.matched

            raise Error, ["app verify failed for #{@app_alias}: runtime digest does not match desired"]
          end

          def stamp_applied
            previous = @store.load_applied
            prior = previous.app(@app_alias)
            applied = previous.with_app(
              @app_alias,
              digest: desired_digest,
              migrated_digest: prior&.migrated_digest || desired_digest,
            )
            @store.save_applied(applied)
            @pins = @store.merge
          end
        end
      end
    end
  end
end
