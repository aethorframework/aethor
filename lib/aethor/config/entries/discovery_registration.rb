# frozen_string_literal: true

module Aethor
  module Config
    module Entries
      # Reads whether a workspace service registers itself with service discovery.
      module DiscoveryRegistration
        module_function

        # @param entry [Hash] raw repository entry
        # @return [Boolean] +true+ unless the entry turns registration off
        def enabled?(entry)
          return entry.fetch(:discovery_register) if entry.key?(:discovery_register)

          section = entry[:discovery]
          return true unless section.is_a?(Hash) && section.key?(:register)

          section[:register] != false
        end
      end
    end
  end
end
