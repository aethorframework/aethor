# frozen_string_literal: true

module Aethor
  module Adapters
    # Optional hooks of an adapter.
    #
    # The contract of a kind is what every adapter answers. A hook is something Aethor may ask in
    # addition, such as the ingress adapter fitting its Compose service to this host. An adapter that
    # does not answer a hook is left as it is, so an extension written against the contract keeps working.
    module Hooks
      module_function

      # @param adapter [Class]
      # @param name [Symbol] the hook
      # @return [Boolean] whether +adapter+ answers the hook
      def answers?(adapter, name)
        adapter.methods.include?(name)
      end

      # @param adapter [Class]
      # @param name [Symbol] the hook
      # @return [Object, nil] what the hook returns, or nil when +adapter+ does not answer it
      def call(adapter, name, ...)
        adapter.public_send(name, ...) if answers?(adapter, name)
      end
    end
  end
end
