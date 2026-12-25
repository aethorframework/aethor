# frozen_string_literal: true

require_relative "../../extensions"

module Aethor
  module Pipeline
    module Rendering
      # The ports the stack publishes on the host (the ingress on 80 and 443, the database on its host port), as the
      # +:host_ports+ policy says: kept by default, and all removed when an extension turns the policy off because it
      # runs the stacks behind its own entry.
      module HostPorts
        KEYS = [:ports, "ports"].freeze

        module_function

        # @param merged [Hash] the merged Compose document
        # @return [Hash] +merged+, with no service publishing a port when the policy is off
        def apply(merged)
          services(merged).each_value { |service| unpublish(service) } unless Extensions.policy(:host_ports)
          merged
        end

        # @param merged [Hash]
        # @return [Hash] its services, or none
        def services(merged)
          found = merged[:services] || merged["services"]
          found.is_a?(Hash) ? found : {}
        end

        # @param service [Object] one Compose service
        # @return [void]
        def unpublish(service)
          KEYS.each { |key| service.delete(key) } if service.is_a?(Hash)
        end
      end
    end
  end
end
