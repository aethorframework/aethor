# frozen_string_literal: true

require_relative "../../../config/entries/repository"
require_relative "../../../support/validation/rule_set"
require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      module Workspace
        # Domain rules that dry-schema cannot express for workspace documents.
        module Semantics
          SCOPE = "pipeline.pack.workspace.semantics"
          RETIRED_TOP_LEVEL_KEYS = %i[capabilities toolchain].freeze
          # Names a workspace cannot take: +aethor+ names what is the host's, not a workspace's
          # (+aethor.localhost+ and the names under it).
          RESERVED_NAMES = %w[aethor].freeze

          module_function

          # @param raw [Hash]
          # @return [Array<String>]
          def validate(raw)
            Support::Validation::RuleSet.new(
              method(:retired_repositories_key),
              ->(document) { service_remotes(document[:services]) },
              method(:retired_top_level_keys),
              method(:forbidden_keys),
              method(:reserved_name),
            ).call(raw)
          end

          # @param raw [Hash]
          # @return [Array<String>]
          def reserved_name(raw)
            metadata = raw[:metadata]
            name = metadata[:name].to_s.strip.downcase if metadata.is_a?(Hash)
            return [] unless RESERVED_NAMES.include?(name)

            [I18n.t("#{SCOPE}.reserved_name", name:)]
          end

          # @param raw [Hash]
          # @return [Array<String>]
          def retired_top_level_keys(raw)
            RETIRED_TOP_LEVEL_KEYS.filter_map do |key|
              next unless raw.key?(key)

              I18n.t("#{SCOPE}.retired_top_level_key", key:)
            end
          end

          # @param raw [Hash]
          # @return [Array<String>]
          def retired_repositories_key(raw)
            return [] unless raw.key?(:repositories)

            [I18n.t("#{SCOPE}.retired_repositories_key")]
          end

          # @param services [Hash, nil]
          # @return [Array<String>]
          def service_remotes(services)
            return [] unless services.is_a?(Hash)

            services.filter_map { |name, entry| service_remote_error(name, entry) }
          end

          # @param name [Symbol, String]
          # @param entry [Object]
          # @return [String, nil]
          def service_remote_error(name, entry)
            remote = declared_remote(entry)
            return unless remote

            validate_remote(remote, "services.#{name}.repository")
          end

          # @param entry [Object]
          # @return [String, nil]
          def declared_remote(entry)
            repository = entry[:repository] if entry.is_a?(Hash)
            repository[:remote] if repository.is_a?(Hash)
          end

          # @param raw [Hash]
          # @return [Array<String>]
          def forbidden_keys(raw)
            collect_forbidden(raw, [])
          end

          # @param value [Object]
          # @param path [Array]
          # @return [Array<String>]
          def collect_forbidden(value, path)
            case value
            when Hash
              value.flat_map { |key, child| forbidden_for_key(key, child, path) }
            when Array
              value.each_with_index.flat_map { |child, index| collect_forbidden(child, path + [index]) }
            else
              []
            end
          end

          # @param key [Object]
          # @param value [Object]
          # @param path [Array]
          # @return [Array<String>]
          def forbidden_for_key(key, value, path)
            key_sym = key.to_sym
            nested_path = path + [key_sym]
            errors = []

            if forbidden_runtime_key?(key_sym, path)
              errors << I18n.t("#{SCOPE}.forbidden_in_workspace", path: nested_path.join("."))
            end

            errors + collect_forbidden(value, nested_path)
          end

          # @param key [Symbol]
          # @param path [Array]
          # @return [Boolean]
          def forbidden_runtime_key?(key, path)
            return true if Schema::FORBIDDEN_KEYS.include?(key)

            key == :implementation && path.last == :runtime && path[-2] != :toolchain
          end

          # @param remote [String]
          # @param prefix [String]
          # @return [String, nil]
          def validate_remote(remote, prefix)
            return if Config::Entries::Repository.valid_remote?(remote)

            I18n.t("#{SCOPE}.remote_invalid", prefix:)
          end
        end
      end
    end
  end
end
