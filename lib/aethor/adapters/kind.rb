# frozen_string_literal: true

module Aethor
  module Adapters
    # One kind of adapter.
    #
    # +extension_name+ is the name an extension uses for the kind (nil when extensions cannot add to
    # it); +id_method+ is the class method that gives an adapter registered by an extension its id.
    Kind = Data.define(:id, :group, :contract, :built_in, :extension_name, :id_method) do
      # @return [Boolean]
      def extensible?
        !extension_name.to_s.empty?
      end

      # @param adapter [Class]
      # @return [String] the id of an adapter an extension registered
      def adapter_id(adapter)
        adapter.public_send(id_method).to_s
      end

      # @param provided [Array<Symbol>] the methods an adapter answers
      # @return [Array<Symbol>] the contract methods it lacks
      def missing(provided)
        contract - provided
      end

      # @return [Array<Class>] the adapters extensions registered for this kind
      def extension_adapters
        return [] unless extensible?

        require_relative "../extensions"
        Aethor::Extensions.adapters(extension_name)
      end

      # @param wanted [String]
      # @return [Class, nil] the built-in adapter with that id (loaded on first use), else one an
      #   extension added
      def find(wanted)
        built_in_adapter(wanted) || extension_adapters.find { |adapter| adapter_id(adapter) == wanted }
      end

      # @return [Array<String>] built-in ids, then those extensions add
      def ids
        [*built_in.keys, *extension_adapters.map { |adapter| adapter_id(adapter) }].uniq
      end

      private

      def built_in_adapter(wanted)
        path, constant = built_in[wanted]
        return unless path

        require_relative(path)
        Aethor::Adapters.const_get(constant)
      end
    end
  end
end
