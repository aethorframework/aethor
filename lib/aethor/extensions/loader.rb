# frozen_string_literal: true

require_relative "discovery"

module Aethor
  module Extensions
    # Requires each discovered extension in gem-name order, then seals the registry.
    class Loader
      # @param registry [Registry]
      # @param discovery [#call] returns candidates
      def initialize(registry, discovery = Discovery.new)
        @registry = registry
        @discovery = discovery
      end

      # @return [void]
      # @raise [Error] when an extension cannot be required
      def call
        return if @registry.sealed?

        @discovery.call.each(&:require_extension)
        @registry.seal
      end
    end
  end
end
