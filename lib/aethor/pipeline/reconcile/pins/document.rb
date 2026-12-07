# frozen_string_literal: true

require_relative "../schema"

module Aethor
  module Pipeline
    module Reconcile
      module Pins
        # Desired digests for modules/apps at one reconcile target.
        Document = Data.define(:modules, :apps) do
          class << self
            # @param raw [Hash, nil]
            # @return [Document]
            def build(raw = {})
              hash = raw.is_a?(Hash) ? raw : {}
              new(
                modules: digest_map(hash[:modules] || hash["modules"]),
                apps: digest_map(hash[:apps] || hash["apps"]),
              )
            end

            private

            def digest_map(raw)
              return {}.freeze unless raw.is_a?(Hash)

              raw.each_with_object({}) do |(name, body), memo|
                digest = extract_digest(body)
                memo[name.to_s] = digest if digest
              end.freeze
            end

            def extract_digest(body)
              value =
                case body
                when Hash then body[:digest] || body["digest"]
                when String, Symbol then body
                end
              text = value.to_s.strip
              text unless text.empty?
            end
          end

          # @param name [String]
          # @return [String, nil]
          def app_digest(name)
            apps[name.to_s]
          end
        end

        # Last-applied image + migrate digests for a target.
        Applied = Data.define(:apps) do
          # +digest+ = last successful app rollout; +migrated_digest+ = last successful migrate.
          AppState = Data.define(:digest, :migrated_digest) do
            # @return [Hash]
            def to_h
              { "digest" => digest, "migrated_digest" => migrated_digest }.compact
            end
          end

          class << self
            # @param raw [Hash, nil]
            # @return [Applied]
            def build(raw = {})
              hash = raw.is_a?(Hash) ? raw : {}
              apps_raw = hash[:apps] || hash["apps"] || {}
              new(apps: build_apps(apps_raw).freeze)
            end

            private

            def build_apps(apps_raw)
              return {} unless apps_raw.is_a?(Hash)

              apps_raw.each_with_object({}) do |(name, body), memo|
                state = app_state_from(body)
                memo[name.to_s] = state if state
              end
            end

            def app_state_from(body)
              return unless body.is_a?(Hash)

              digest = blank_to_nil(body[:digest] || body["digest"])
              migrated = blank_to_nil(body[:migrated_digest] || body["migrated_digest"])
              return if digest.to_s.empty? && migrated.to_s.empty?

              AppState.new(digest:, migrated_digest: migrated)
            end

            def blank_to_nil(value)
              text = value.to_s.strip
              text unless text.empty?
            end
          end

          # @param name [String]
          # @return [AppState, nil]
          def app(name)
            apps[name.to_s]
          end

          # @param name [String]
          # @param digest [String, nil]
          # @param migrated_digest [String, nil]
          # @return [Applied]
          def with_app(name, digest:, migrated_digest:)
            next_apps = apps.dup
            next_apps[name.to_s] = AppState.new(digest:, migrated_digest:)
            self.class.new(apps: next_apps.freeze)
          end

          # @return [Hash]
          def to_h
            {
              "schema_version" => Schema::PINS_SCHEMA_VERSION,
              "apps" => apps.transform_values(&:to_h),
            }
          end
        end
      end
    end
  end
end
