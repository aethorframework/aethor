# frozen_string_literal: true

require_relative "errors"
require_relative "policies"

module Aethor
  module Extensions
    # Ordered set of registered extensions. Closed once the loader seals it.
    class Registry
      def initialize
        @extensions = []
        @sealed = false
      end

      # @return [Boolean]
      def sealed?
        @sealed
      end

      # @return [void]
      def seal
        @sealed = true
        @extensions.freeze
      end

      # @raise [Error] when the registry is sealed
      # @return [void]
      def assert_open
        raise Error, "extensions cannot be registered after loading" if sealed?
      end

      # @param extension [Extension]
      # @return [void]
      # @raise [Error] when sealed or when the name is already registered
      def add(extension)
        assert_open
        assert_unique(extension)
        @extensions << extension
      end

      # @return [Array<String>]
      def commands_paths
        @extensions.flat_map(&:commands_paths)
      end

      # @return [Array<Class>]
      def doctor_check_classes
        @extensions.flat_map(&:doctor_check_classes)
      end

      # @return [Array<String>]
      def locale_globs
        @extensions.flat_map(&:locale_globs)
      end

      # @return [Array<String>] in registration order, without duplicates
      def packages
        @extensions.flat_map(&:package_names).uniq
      end

      # @return [Array<ConfigurationKind>]
      def configuration_kinds
        @extensions.flat_map(&:configuration_kinds)
      end

      # @param name [Symbol, String]
      # @return [ConfigurationKind, nil]
      def configuration_kind(name)
        configuration_kinds.find { |kind| kind.name == name.to_s.to_sym }
      end

      # @param kind [Symbol]
      # @return [Array<Class>]
      def adapters(kind)
        @extensions.flat_map(&:adapter_registrations).select { |pair| pair.first == kind }.map(&:last)
      end

      # @param name [Symbol]
      # @return [Boolean] last explicit override, or the default
      def policy(name)
        Policies.resolve(name, @extensions.map(&:policies))
      end

      private

      def assert_unique(extension)
        name = extension.name
        raise Error, "extension #{name} is already registered" if @extensions.any? { |known| known.name == name }

        clash = extension.configuration_kinds.flat_map(&:keys) & configuration_kinds.flat_map(&:keys)
        raise Error, "configuration kind #{clash.first} is already registered" unless clash.empty?
      end
    end
  end
end
