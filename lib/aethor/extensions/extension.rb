# frozen_string_literal: true

require_relative "../adapters/registry"
require_relative "configuration_kind"
require_relative "errors"
require_relative "policies"

module Aethor
  module Extensions
    # What one extension contributes. Built by the block passed to {Extensions.register}.
    class Extension
      # The kinds of adapter an extension may add, as {Aethor::Adapters::Registry} names them.
      ADAPTER_KINDS = Aethor::Adapters::Registry.extension_kinds.freeze

      # @return [String]
      attr_reader :name

      # @return [Array<ConfigurationKind>]
      def configuration_kinds
        @lists[:configuration_kinds]
      end

      # @return [Array<Array(Symbol, Class)>] adapter registrations as +[kind, class]+
      def adapter_registrations
        @lists[:adapter_registrations]
      end

      # @return [Hash{Symbol => Boolean}] policy overrides
      attr_reader :policies

      # @param name [String]
      def initialize(name)
        @name = name
        @lists = Hash.new { |hash, key| hash[key] = [] }
        @policies = {}
      end

      # @return [Array<String>] directories holding command files
      def commands_paths
        @lists[:commands_paths]
      end

      # @return [Array<Class>] doctor check classes
      def doctor_check_classes
        @lists[:doctor_check_classes]
      end

      # @return [Array<String>] locale file globs
      def locale_globs
        @lists[:locale_globs]
      end

      # @return [Array<String>] gem names updated together with aethor
      def package_names
        @lists[:package_names]
      end

      # Adds a directory of command files laid out as +<namespace>/<verb>.rb+.
      #
      # @param directory [String]
      # @return [void]
      def commands_path(directory)
        commands_paths << File.expand_path(directory)
      end

      # Adds doctor checks, run after the built-in ones.
      #
      # @param classes [Array<Class>]
      # @return [void]
      def doctor_checks(*classes)
        doctor_check_classes.concat(classes)
      end

      # Adds locale file globs to the I18n load path.
      #
      # @param globs [Array<String>]
      # @return [void]
      def locales(*globs)
        locale_globs.concat(globs)
      end

      # Declares gems that +aethor self-update+ updates before aethor itself.
      #
      # @param gem_names [Array<String>]
      # @return [void]
      # @raise [Error] when a name is blank
      def packages(*gem_names)
        names = gem_names.map { |name| name.to_s.strip }
        raise Error, "package names must not be blank" if names.any?(&:empty?)

        package_names.concat(names)
      end

      # Declares a configuration kind: a directory of +.aethor/+, next to +workspace.yml+, together with
      # its contract, resolver, reconcile target and inventory (see {ConfigurationKind}).
      #
      # @param attributes [Hash] +:name+, +:directory+, +:contract+, +:resolver+, +:target+, +:inventory+
      # @return [void]
      # @raise [Error] when an attribute is missing or invalid
      def configuration_kind(**attributes)
        configuration_kinds << ConfigurationKind::Factory.build(**attributes)
      end

      # Registers an adapter class in a registry owned by Aethor.
      #
      # @param kind [Symbol] one of {ADAPTER_KINDS}
      # @param adapter_class [Class]
      # @return [void]
      # @raise [Error] when the kind is unknown
      def adapters(kind, adapter_class)
        raise Error, "unknown adapter kind #{kind.inspect}" unless ADAPTER_KINDS.include?(kind)

        adapter_registrations << [kind, adapter_class]
      end

      # Overrides a named policy.
      #
      # @param policy_name [Symbol]
      # @param value [Boolean]
      # @return [void]
      # @raise [Error] when the policy or the value is invalid
      def policy(policy_name, value)
        @policies[Policies.validate_name!(policy_name)] = Policies.validate_value!(policy_name, value)
      end

      # Freezes every contribution.
      #
      # @return [Extension] self
      def finish
        [
          commands_paths,
          doctor_check_classes,
          locale_globs,
          package_names,
          configuration_kinds,
          adapter_registrations,
          @lists,
          @policies,
        ].each(&:freeze)
        freeze
      end
    end
  end
end
