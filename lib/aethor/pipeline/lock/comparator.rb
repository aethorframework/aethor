# frozen_string_literal: true

module Aethor
  module Pipeline
    module Lock
      # Detects drift between a lock file and the current resolved platform state.
      class Comparator
        SCOPE = "pipeline.lock.comparator"

        class << self
          # @param locked [Document]
          # @param current [Document]
          # @return [Array<String>]
          def drift(locked:, current:)
            new(locked:, current:).drift
          end
        end

        # @param locked [Document]
        # @param current [Document]
        def initialize(locked:, current:)
          @locked = locked
          @current = current
        end

        # @return [Array<String>]
        def drift
          ProfileDrift.new(locked:, current:).call +
            HostDrift.new(locked:, current:).call +
            RuntimeDrift.new(locked:, current:).call +
            ModuleDrift.new(locked:, current:).call
        end

        private

        attr_reader :locked, :current

        # Profile metadata drift messages.
        class ProfileDrift
          # @param locked [Document]
          # @param current [Document]
          def initialize(locked:, current:)
            @locked_meta = locked.metadata
            @current_meta = current.metadata
          end

          # @return [Array<String>]
          def call
            %i[workspace platform profile].filter_map { |field| field_drift(field) }
          end

          private

          attr_reader :locked_meta, :current_meta

          def field_drift(field)
            locked_value = locked_meta.public_send(field)
            current_value = current_meta.public_send(field)
            return if locked_value == current_value

            I18n.t("#{Comparator::SCOPE}.metadata_drifted", field:, from: locked_value, to: current_value)
          end
        end

        # Host workstation tool drift messages.
        class HostDrift
          # @param locked [Document]
          # @param current [Document]
          def initialize(locked:, current:)
            @locked = locked.host
            @current = current.host
          end

          # @return [Array<String>]
          def call
            manager_drift + tool_drift
          end

          private

          attr_reader :locked, :current

          def manager_drift
            %i[package_manager runtime_manager].filter_map do |field|
              locked_value = locked.public_send(field)
              current_value = current.public_send(field)
              next if locked_value == current_value

              I18n.t("#{Comparator::SCOPE}.host_field_drifted", field:, from: locked_value, to: current_value)
            end
          end

          def tool_drift
            ToolDrift.new(locked:, current:).call
          end
        end

        # Host tool membership and version drift messages.
        class ToolDrift
          # @param locked [Document::Host]
          # @param current [Document::Host]
          def initialize(locked:, current:)
            @locked = locked
            @current = current
          end

          # @return [Array<String>]
          def call
            missing + removed + shared_version_drift
          end

          private

          attr_reader :locked, :current

          def locked_names = locked.tools.keys.sort

          def current_names = current.tools.keys.sort

          def missing
            (current_names - locked_names).map do |name|
              I18n.t("#{Comparator::SCOPE}.host_tool_not_in_lock", name:)
            end
          end

          def removed
            (locked_names - current_names).map do |name|
              I18n.t("#{Comparator::SCOPE}.host_tool_removed", name:)
            end
          end

          def shared_version_drift
            (locked_names & current_names).filter_map do |name|
              from = locked.tools.fetch(name).version
              to = current.tools.fetch(name).version
              next if from == to

              I18n.t("#{Comparator::SCOPE}.host_tool_version_drifted", name:, from:, to:)
            end
          end
        end

        # Runtime implementation drift messages.
        class RuntimeDrift
          # @param locked [Document]
          # @param current [Document]
          def initialize(locked:, current:)
            @locked_impl = locked.runtime.implementation
            @current_impl = current.runtime.implementation
          end

          # @return [Array<String>]
          def call
            return [] if locked_impl == current_impl

            [I18n.t("#{Comparator::SCOPE}.runtime_implementation_drifted", from: locked_impl, to: current_impl)]
          end

          private

          attr_reader :locked_impl, :current_impl
        end

        # Module membership and field drift messages.
        class ModuleDrift
          # @param locked [Document]
          # @param current [Document]
          def initialize(locked:, current:)
            @locked = locked
            @current = current
          end

          # @return [Array<String>]
          def call
            missing + removed + shared_entry_drift
          end

          private

          attr_reader :locked, :current

          def locked_names = locked.modules.keys.sort

          def current_names = current.modules.keys.sort

          def missing
            (current_names - locked_names).map do |name|
              I18n.t("#{Comparator::SCOPE}.module_not_in_lock", name:)
            end
          end

          def removed
            (locked_names - current_names).map do |name|
              I18n.t("#{Comparator::SCOPE}.module_removed", name:)
            end
          end

          def shared_entry_drift
            (locked_names & current_names).flat_map { |name| EntryDrift.new(name:, locked:, current:).call }
          end
        end

        # Field-level drift for one shared module.
        class EntryDrift
          # @param name [String]
          # @param locked [Document]
          # @param current [Document]
          def initialize(name:, locked:, current:)
            @name = name
            @locked_entry = locked.module_entry(name)
            @current_entry = current.module_entry(name)
          end

          # @return [Array<String>]
          def call
            %i[version image digest].filter_map { |field| field_message(field) }
          end

          private

          attr_reader :name, :locked_entry, :current_entry

          def field_message(field)
            from = locked_entry.public_send(field)
            to = current_entry.public_send(field)
            return if field == :digest && !from
            return if from == to

            format_message(field, from, to)
          end

          def format_message(field, from, to)
            case field
            when :image
              I18n.t("#{Comparator::SCOPE}.module_image_drifted", name:, from: from.inspect, to: to.inspect)
            else
              I18n.t("#{Comparator::SCOPE}.module_field_drifted", name:, field:, from:, to:)
            end
          end
        end
      end
    end
  end
end
