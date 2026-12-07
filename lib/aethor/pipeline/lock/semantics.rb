# frozen_string_literal: true

require_relative "../../config/install_state"
require_relative "../../config/runtime_manager"
require_relative "../capability_registry"
require_relative "../../support/validation/optional_facet"
require_relative "../../support/validation/rule_set"
require_relative "schema"

module Aethor
  module Pipeline
    module Lock
      # Domain rules for aethor.lock beyond dry-schema structural validation.
      module Semantics
        SCOPE = "pipeline.lock.semantics"

        module_function

        # @param raw [Hash]
        # @return [Array<String>]
        def validate(raw)
          return [] unless raw.is_a?(Hash)

          Support::Validation::RuleSet.new(
            method(:host_rule),
            method(:runtime_rule),
            method(:modules_rule),
            method(:compatibility_rule),
          ).call(raw)
        end

        # @param raw [Hash]
        # @return [Array<String>]
        def host_rule(raw)
          host(raw[:host])
        end

        # @param raw [Hash]
        # @return [Array<String>]
        def runtime_rule(raw)
          runtime(raw[:runtime])
        end

        # @param raw [Hash]
        # @return [Array<String>]
        def modules_rule(raw)
          modules(raw[:modules])
        end

        # @param raw [Hash]
        # @return [Array<String>]
        def compatibility_rule(raw)
          compatibility(raw[:compatibility], raw[:modules])
        end

        # @param host [Hash, nil]
        # @return [Array<String>]
        def host(host)
          return [] unless host.is_a?(Hash)

          package_manager_errors(host[:package_manager]) +
            runtime_manager_errors(host[:runtime_manager]) +
            host_tools(host[:tools])
        end

        # @param package_manager [Object]
        # @return [Array<String>]
        def package_manager_errors(package_manager)
          return [] if package_manager.to_s == Aethor::Config::InstallState::DEFAULT_PACKAGE_MANAGER

          [I18n.t("#{SCOPE}.package_manager_unknown")]
        end

        # @param runtime_manager [Object]
        # @return [Array<String>]
        def runtime_manager_errors(runtime_manager)
          return [] if Config::RuntimeManager.known?(runtime_manager.to_s)

          [I18n.t("#{SCOPE}.runtime_manager_unknown")]
        end

        # @param tools [Hash, nil]
        # @return [Array<String>]
        def host_tools(tools)
          return [] unless tools.is_a?(Hash)

          tools.flat_map { |name, entry| host_tool_entry(name, entry) }
        end

        # @param name [Object]
        # @param entry [Object]
        # @return [Array<String>]
        def host_tool_entry(name, entry)
          prefix = "host.tools.#{name}"
          return [I18n.t("#{SCOPE}.must_be_mapping", prefix:)] unless entry.is_a?(Hash)

          host_tool_version_errors(prefix, entry[:version])
        end

        # @param prefix [String]
        # @param version [Object]
        # @return [Array<String>]
        def host_tool_version_errors(prefix, version)
          version_error = I18n.t("#{SCOPE}.version_must_be_string", prefix:)
          case version
          when NilClass then []
          when String
            return [version_error] if version.empty?

            []
          else
            [version_error]
          end
        end

        # @param runtime [Hash, nil]
        # @return [Array<String>]
        def runtime(runtime)
          return [] unless runtime.is_a?(Hash)

          implementation = runtime[:implementation]
          return [] if Pipeline::CapabilityRegistry::RUNTIMES.include?(implementation.to_sym)

          [I18n.t("#{SCOPE}.runtime_implementation_unknown")]
        end

        # @param modules [Hash, nil]
        # @return [Array<String>]
        def modules(modules)
          return [] unless modules.is_a?(Hash)

          modules.flat_map { |name, entry| module_entry(name, entry) }
        end

        # @param compatibility [Hash, nil]
        # @param modules [Hash, nil]
        # @return [Array<String>]
        def compatibility(compatibility, modules)
          return [] unless compatibility.is_a?(Hash)

          count = compatibility[:module_count]
          return [] unless count.is_a?(Integer) && modules.is_a?(Hash)
          return [] if count == modules.size

          [I18n.t("#{SCOPE}.module_count_mismatch")]
        end

        # @param name [Object]
        # @param entry [Object]
        # @return [Array<String>]
        def module_entry(name, entry)
          prefix = "modules.#{name}"
          return [I18n.t("#{SCOPE}.must_be_mapping", prefix:)] unless entry.is_a?(Hash)

          unknown_module_error(prefix, name) + module_version_errors(prefix, entry[:version])
        end

        # @param prefix [String]
        # @param name [Object]
        # @return [Array<String>]
        def unknown_module_error(prefix, name)
          return [] if Pipeline::CapabilityRegistry.known_module?(name.to_s)

          [I18n.t("#{SCOPE}.unknown_module", prefix:)]
        end

        # @param prefix [String]
        # @param version [Object]
        # @return [Array<String>]
        def module_version_errors(prefix, version)
          version_error = I18n.t("#{SCOPE}.version_must_be_string", prefix:)
          case version
          when String
            return [version_error] if version.empty?

            module_version(version)
          else
            [version_error]
          end
        end

        # @param version [String]
        # @return [Array<String>]
        def module_version(version)
          return [] if version.empty?

          Gem::Version.new(version)
          []
        rescue ArgumentError
          []
        end
      end
    end
  end
end
