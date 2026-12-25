# frozen_string_literal: true

module Aethor
  module Extensions
    # Named policies an extension may override, with their defaults:
    #
    # - +installation_binding+: one workspace per installation (see Workspace::Binding::InstallationBinding).
    # - +host_ports+: the stack publishes ports on the host (the ingress on 80 and 443, the database on its host port),
    #   and the portal shows them. An extension that runs the stacks behind its own entry turns it off: then no service
    #   publishes a port.
    module Policies
      DEFAULTS = { installation_binding: true, host_ports: true }.freeze

      class << self
        # @param name [Symbol]
        # @param overrides [Array<Hash{Symbol => Boolean}>] in registration order
        # @return [Boolean] the last override that sets +name+, else the default
        def resolve(name, overrides)
          validate_name!(name)
          found = overrides.reverse.find { |policies| policies.key?(name) }
          (found || DEFAULTS).fetch(name)
        end

        # @param name [Symbol]
        # @return [Symbol] +name+ when it is a known policy
        # @raise [Error] when the policy is unknown
        def validate_name!(name)
          return name if DEFAULTS.key?(name)

          raise Error, "unknown policy #{name.inspect}"
        end

        # @param name [Symbol]
        # @param value [Object]
        # @return [Boolean] +value+ when it is +true+ or +false+
        # @raise [Error] when the value is not a boolean
        def validate_value!(name, value)
          return value if [true, false].include?(value)

          raise Error, "policy #{name.inspect} must be true or false"
        end
      end
    end
  end
end
