# frozen_string_literal: true

module Aethor
  module Support
    # Process-scoped verbose mode for the current CLI command invocation.
    module Verbosity
      THREAD_KEY = :aethor_verbosity_enabled

      class << self
        # @return [Boolean]
        def enabled?
          Thread.current[THREAD_KEY] == true
        end

        # @param hash [Hash, nil] Thor-style options keyed by symbol or string
        # @return [Boolean] whether +verbose+ is set in +hash+
        def requested_in?(hash)
          return false unless hash

          !!(hash[:verbose] || hash["verbose"])
        end

        # @param value [Boolean]
        # @return [void]
        def enabled=(value)
          Thread.current[THREAD_KEY] = value
        end

        # @yield
        # @param value [Boolean]
        # @return [Object] block result
        def with(value)
          thread = Thread.current
          previous = thread[THREAD_KEY]
          self.enabled = value
          yield
        ensure
          thread[THREAD_KEY] = previous
        end
      end
    end
  end
end
