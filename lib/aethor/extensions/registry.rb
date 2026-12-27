# frozen_string_literal: true

require_relative "aggregates"
require_relative "errors"
require_relative "policies"

module Aethor
  module Extensions
    # Ordered set of registered extensions. Closed once the loader seals it.
    class Registry
      include Aggregates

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

      # @return [Array<String>] in registration order, without duplicates
      def packages
        @extensions.flat_map(&:package_names).uniq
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

        assert_claims_free(extension)
      end

      def assert_claims_free(extension)
        assert_free(
          extension.configuration_kinds.flat_map(&:keys),
          configuration_kinds.flat_map(&:keys),
          "configuration kind",
        )
        assert_free(extension.pack_file_names, pack_file_names, "pack file")
        assert_free(extension.workspace_sections.map(&:name), workspace_sections.map(&:name), "workspace section")
        assert_free(extension.capability_kinds.map(&:name), capability_kinds.map(&:name), "capability")
      end

      def assert_free(wanted, taken, label)
        first = (wanted & taken).first
        raise Error, "#{label} #{first} is already registered" if first
      end
    end
  end
end
