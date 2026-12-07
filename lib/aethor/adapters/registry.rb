# frozen_string_literal: true

require "forwardable"

require_relative "kinds"

module Aethor
  module Adapters
    # The one catalog of interchangeable tools: package managers, runtimes, ingresses and so on.
    #
    # Each kind has a contract: the class methods every adapter of the kind answers. The built-in
    # adapters of a kind are listed in {Kinds} by id and loaded on first use. Extensions add adapters of
    # the kinds they may extend with +extension.adapters(kind, klass)+; a kind names the method that
    # gives such an adapter its id.
    #
    # The first built-in adapter of a kind is its default: the package manager a user starts with,
    # the module a capability activates when a profile names none.
    #
    # A README next to each kind states the same contract in words.
    class Registry
      # Raised when an adapter id or kind is unknown, or an adapter breaks its contract.
      class Error < StandardError
      end

      class << self
        extend Forwardable

        def_delegators :default, :find, :ids, :all, :default_adapter, :services, :service

        # @return [Registry]
        def default
          DEFAULT
        end

        # @return [Array<Symbol>] the kind names an extension may pass to +adapters+
        def extension_kinds
          Kinds::ALL.filter_map(&:extension_name)
        end
      end

      # @param kinds [Array<Kind>]
      def initialize(kinds = Kinds::ALL)
        @kinds = kinds.to_h { |kind| [kind.id, kind] }
      end

      # @param kind_id [Symbol]
      # @return [Kind]
      # @raise [Error] when the kind is unknown
      def kind(kind_id)
        kinds.fetch(kind_id.to_sym) { raise(Error, "unknown adapter kind #{kind_id.inspect}") }
      end

      # @param kind_id [Symbol]
      # @param adapter_id [String, Symbol]
      # @return [Class, nil] the built-in adapter with that id, else one an extension added
      # @raise [Error] when the kind is unknown
      def find(kind_id, adapter_id)
        kind(kind_id).find(adapter_id.to_s)
      end

      # @param kind_id [Symbol]
      # @return [Array<String>] built-in ids, then those extensions add
      def ids(kind_id)
        kind(kind_id).ids
      end

      # @param kind_id [Symbol]
      # @return [Array<Class>]
      def all(kind_id)
        ids(kind_id).filter_map { |id| find(kind_id, id) }
      end

      # @param kind_id [Symbol]
      # @return [Class] the first built-in adapter of the kind
      # @raise [Error] when the kind has no built-in adapter
      def default_adapter(kind_id)
        id = kind(kind_id).built_in.keys.first
        raise(Error, "#{kind_id} has no built-in adapter") unless id

        find(kind_id, id)
      end

      # @return [Array<Class>] the default adapter of each capability that stands for a catalog module
      def services
        Kinds::SERVICES.map { |kind_id| default_adapter(kind_id) }
      end

      # @param module_name [String]
      # @return [Class, nil] the capability adapter that stands for the catalog module
      def service(module_name)
        services.find { |adapter| adapter.module_name == module_name.to_s }
      end

      # Checks that +adapter+ answers the contract of the kind.
      #
      # @param kind_id [Symbol]
      # @param adapter [Class]
      # @return [Class] +adapter+
      # @raise [Error] naming the missing methods
      def check_contract(kind_id, adapter)
        missing = kind(kind_id).missing(adapter.methods | adapter.instance_methods)
        return adapter if missing.empty?

        raise(Error, "#{adapter} breaks the #{kind_id} contract: missing #{missing.join(", ")}")
      end

      private

      attr_reader :kinds
    end

    class Registry
      DEFAULT = new
    end
  end
end
