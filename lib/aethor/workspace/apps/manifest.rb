# frozen_string_literal: true

require "yaml"

require_relative "init_steps/shell_command"

module Aethor
  module Workspace
    module Apps
      # Immutable per-repo init overrides read from +.aethor/init.yml+.
      class Manifest
        RELATIVE_PATH = File.join(".aethor", "init.yml").freeze

        class << self
          # @param path [String] repository root
          # @return [Boolean]
          def exist?(path)
            File.file?(file_path(path))
          end

          # @param path [String] repository root
          # @return [Aethor::Workspace::Apps::Manifest, nil]
          def load(path)
            return unless exist?(path)

            raw = YAML.safe_load_file(file_path(path), symbolize_names: true) || {}
            new(raw)
          end

          # @param path [String]
          # @return [String]
          def file_path(path)
            File.join(path, RELATIVE_PATH)
          end
        end

        # @param raw [Hash]
        def initialize(raw)
          @raw = raw.freeze
        end

        # @return [Symbol, nil]
        def project_type
          raw[:type]&.to_sym
        end

        # @return [Array<Symbol>]
        def disabled_ids
          @_disabled_ids ||= Array(raw[:disable]).map { |id| id.to_sym }.freeze
        end

        # @param id [Symbol]
        # @return [Boolean]
        def disabled?(id)
          disabled_ids.include?(id.to_sym)
        end

        # @param id [Symbol]
        # @return [Hash, nil]
        def replace_entry(id)
          replacements[id.to_sym]
        end

        # @return [Array<Hash>]
        def append_entries
          @_append_entries ||= Array(raw[:append]).map { |entry| entry.transform_keys(&:to_sym).freeze }.freeze
        end

        # @param capabilities [Array<Class>]
        # @return [Array<Class>]
        def apply_to(capabilities)
          ManifestApplicator.new(self).apply(capabilities)
        end

        private

        attr_reader :raw

        def replacements
          @_replacements ||= begin
            source = raw[:replace] || {}
            source.each_with_object({}) do |(key, value), memo|
              memo[key.to_sym] = value.transform_keys(&:to_sym).freeze
            end.freeze
          end
        end
      end

      # Stands for a repository without +.aethor/init.yml+: its capabilities run as they are.
      module NullManifest
        module_function

        # @param capabilities [Array<Class>]
        # @return [Array<Class>] the same list
        def apply_to(capabilities)
          capabilities
        end
      end

      # Applies manifest disable/replace/append rules to a capability list.
      class ManifestApplicator
        # @param manifest [Aethor::Workspace::Apps::Manifest]
        def initialize(manifest)
          @manifest = manifest
        end

        # @param capabilities [Array<Class>]
        # @return [Array<Class>]
        def apply(capabilities)
          replaced = reject_disabled(capabilities).map { |capability| replaced_or_original(capability) }
          replaced + append_capabilities
        end

        private

        attr_reader :manifest

        def reject_disabled(capabilities)
          capabilities.reject { |capability| manifest.disabled?(capability.id) }
        end

        def replaced_or_original(capability)
          id = capability.id
          run = manifest.replace_entry(id)&.[](:run)
          run ? InitSteps::ShellCommand.define(id: id, command: run) : capability
        end

        def append_capabilities
          manifest.append_entries.filter_map do |entry|
            id, run = entry.values_at(:id, :run)
            next unless run

            InitSteps::ShellCommand.define(id: id || :custom, command: run)
          end
        end
      end
    end
  end
end
