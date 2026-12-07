# frozen_string_literal: true

require "pathname"

require_relative "../capability_registry"
require_relative "../../support/validation/optional_facet"
require_relative "../../support/validation/rule_set"
require_relative "schema"

module Aethor
  module Pipeline
    module Modules
      # Domain rules for module manifests beyond dry-schema structural validation.
      module Semantics
        SCOPE = "pipeline.modules.semantics"

        module_function

        # @param raw [Hash]
        # @param root [String]
        # @return [Array<String>]
        def validate(raw, root: Schema::MODULES_ROOT)
          return [] unless raw.is_a?(Hash)

          Support::Validation::RuleSet.new(
            method(:metadata_name_rule),
            method(:capabilities_rule),
            method(:dependencies_rule),
            ->(document) { assets(document[:assets], root) },
          ).call(raw)
        end

        # @param raw [Hash]
        # @return [Array<String>]
        def metadata_name_rule(raw)
          metadata_name(raw)
        end

        # @param raw [Hash]
        # @return [Array<String>]
        def capabilities_rule(raw)
          capabilities(raw[:capabilities])
        end

        # @param raw [Hash]
        # @return [Array<String>]
        def dependencies_rule(raw)
          dependencies(raw[:dependencies])
        end

        # @param raw [Hash]
        # @return [Array<String>]
        def metadata_name(raw)
          metadata = raw[:metadata]
          return [] unless metadata.is_a?(Hash)

          name = metadata[:name]
          return [] if Pipeline::CapabilityRegistry.known_module?(name)

          [I18n.t("#{SCOPE}.unregistered_module_name")]
        end

        # @param capabilities [Hash, nil]
        # @return [Array<String>]
        def capabilities(capabilities)
          Support::Validation::OptionalFacet.mapping(capabilities, "capabilities") do |section|
            provides_errors(section[:provides])
          end
        end

        # @param provides [Object, nil]
        # @return [Array<String>]
        def provides_errors(provides)
          case provides
          when NilClass then [I18n.t("#{SCOPE}.provides_required")]
          when Array
            provides.flat_map.with_index { |token, index| capability_token(token, index) }
          else
            [I18n.t("#{SCOPE}.provides_must_be_array")]
          end
        end

        # @param dependencies [Hash, nil]
        # @return [Array<String>]
        def dependencies(dependencies)
          Support::Validation::OptionalFacet.mapping(dependencies, "dependencies") do |section|
            dependency_modules(section[:modules]) + dependency_capabilities(section[:capabilities])
          end
        end

        # @param capabilities [Object, nil]
        # @return [Array<String>]
        def dependency_capabilities(capabilities)
          Support::Validation::OptionalFacet.list(capabilities, "dependencies.capabilities") do |tokens|
            unknown_dependency_capability_tokens(tokens)
          end
        end

        # @param tokens [Array]
        # @return [Array<String>]
        def unknown_dependency_capability_tokens(tokens)
          tokens.flat_map.with_index { |token, index| capability_dependency_token(token, index) }
        end

        # @param token [String]
        # @param index [Integer]
        # @return [Array<String>]
        def capability_dependency_token(token, index)
          return [I18n.t("#{SCOPE}.dependency_capability_must_be_string", index:)] unless token.is_a?(String)

          return [] if Schema::PROVIDES_TOKENS.include?(token)

          [I18n.t("#{SCOPE}.unknown_dependency_capability", index:)]
        end

        # @param modules [Object, nil]
        # @return [Array<String>]
        def dependency_modules(modules)
          Support::Validation::OptionalFacet.list(modules, "dependencies.modules") do |names|
            unknown_dependency_modules(names)
          end
        end

        # @param names [Array]
        # @return [Array<String>]
        def unknown_dependency_modules(names)
          names.flat_map.with_index do |name, index|
            next if Pipeline::CapabilityRegistry.known_module?(name)

            I18n.t("#{SCOPE}.unregistered_dependency", index:)
          end.compact
        end

        # @param assets [Hash, nil]
        # @param root [String]
        # @return [Array<String>]
        def assets(assets, root)
          Support::Validation::OptionalFacet.mapping(assets, "assets") do |section|
            compose_path_errors(section[:compose], root)
          end
        end

        # @param compose [Object, nil]
        # @param root [String]
        # @return [Array<String>]
        def compose_path_errors(compose, root)
          Support::Validation::OptionalFacet.present(compose) do |relative|
            path = Pathname.new(root).join("..", relative).expand_path
            next [] if path.file?

            [I18n.t("#{SCOPE}.compose_missing_file", relative:)]
          end
        end

        # @param token [String]
        # @param index [Integer]
        # @return [Array<String>]
        def capability_token(token, index)
          return [I18n.t("#{SCOPE}.provides_must_be_string", index:)] unless token.is_a?(String)

          return [] if Schema::PROVIDES_TOKENS.include?(token)

          [I18n.t("#{SCOPE}.unknown_capability_token", index:)]
        end
      end
    end
  end
end
