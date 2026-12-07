# frozen_string_literal: true

require "forwardable"
require "time"

require_relative "schema"
require_relative "state_path_layout"

module Aethor
  module Pipeline
    module Reconcile
      # In-memory apply checkpoint for resumable reconcile.
      class Checkpoint
        extend Forwardable

        # Per-resource apply row.
        ResourceStatus = Data.define(:action, :status, :error) do
          # @return [Hash]
          def to_h
            { "action" => action.to_s, "status" => status.to_s, "error" => error }.compact
          end
        end

        # Immutable target + revision metadata for a checkpoint file.
        Header = Data.define(:schema_version, :configuration, :profile, :instance, :revision)

        # @return [Header]
        attr_reader :header
        # @return [Symbol]
        attr_reader :status
        # @return [Hash{String => ResourceStatus}]
        attr_reader :resources
        # @return [String]
        attr_reader :updated_at

        # @!method schema_version
        #   @return [Integer]
        # @!method configuration
        #   @return [String]
        # @!method profile
        #   @return [String]
        # @!method instance
        #   @return [String, nil]
        # @!method revision
        #   @return [Integer]
        def_delegators :header, :schema_version, :configuration, :profile, :instance, :revision

        # @param header [Header]
        # @param status [Symbol]
        # @param resources [Hash{String => ResourceStatus}]
        # @param updated_at [String]
        def initialize(header:, status:, resources:, updated_at:)
          @header = header
          @status = status.to_sym
          @resources = resources
          @updated_at = updated_at
        end

        class << self
          # @param target [Target]
          # @param plan [Plan]
          # @param revision [Integer]
          # @return [Checkpoint]
          def start(target, plan, revision: 1)
            rows = plan.mutating_entries.to_h do |entry|
              [entry.identity, ResourceStatus.new(action: entry.action, status: :pending, error: nil)]
            end

            new(
              header: header_for(target, revision:),
              status: :in_progress,
              resources: rows,
              updated_at: clock,
            )
          end

          # @param raw [Hash]
          # @return [Checkpoint]
          def from_hash(raw)
            new(
              header: header_from(raw),
              status: raw.fetch("status", "pending").to_sym,
              resources: parse_resources(raw["resources"]),
              updated_at: raw.fetch("updated_at") { clock },
            )
          end

          # @return [String]
          def clock
            Time.now.utc.iso8601
          end

          private

          def header_for(target, revision:)
            Header.new(
              schema_version: Schema::SCHEMA_VERSION,
              configuration: target.configuration,
              profile: StatePathLayout.checkpoint_profile_field(target),
              instance: target.instance,
              revision:,
            )
          end

          def header_from(raw)
            Header.new(
              schema_version: raw.fetch("schema_version", Schema::SCHEMA_VERSION),
              configuration: raw.fetch("configuration").to_s,
              profile: raw.fetch("profile").to_s,
              instance: raw["instance"],
              revision: raw.fetch("revision", 1).to_i,
            )
          end

          def parse_resources(raw)
            Hash(raw).each_with_object({}) do |(identity, row), memo|
              memo[identity.to_s] = ResourceStatus.new(
                action: row.fetch("action").to_sym,
                status: row.fetch("status").to_sym,
                error: row["error"],
              )
            end
          end
        end

        # @param identity [String]
        # @return [Boolean]
        def succeeded?(identity)
          resources[identity.to_s]&.status == :succeeded
        end

        # @param entry [PlanEntry]
        # @return [void]
        def mark_succeeded(entry)
          write_row(entry, :succeeded, nil)
          @status = :in_progress
        end

        # @param entry [PlanEntry]
        # @param error [String]
        # @return [void]
        def mark_failed(entry, error)
          write_row(entry, :failed, error.to_s)
          @status = :failed
        end

        # @return [void]
        def mark_apply_succeeded
          @status = :succeeded
          @updated_at = self.class.clock
        end

        # @return [Hash]
        def to_h
          {
            "schema_version" => schema_version,
            "configuration" => configuration,
            "profile" => profile,
            "instance" => instance,
            "revision" => revision,
            "status" => status.to_s,
            "updated_at" => updated_at,
            "resources" => resources.transform_values(&:to_h),
          }
        end

        private

        def write_row(entry, status, error)
          @resources = resources.merge(
            entry.identity.to_s => ResourceStatus.new(action: entry.action.to_sym, status:, error:),
          )
          @updated_at = self.class.clock
        end
      end
    end
  end
end
