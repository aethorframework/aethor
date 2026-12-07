# frozen_string_literal: true

module Aethor
  module Pipeline
    module Networking
      # How local TLS is handled while rendering or provisioning.
      #
      # - +SKIP+: do not touch certificate material (compose materialized for teardown).
      # - +PROVISION+: write certificate files only.
      # - +TRUST+: write certificate files and install the local CA into the OS trust store.
      class TlsMode
        # @param name [Symbol]
        # @param provision [Boolean]
        # @param trust [Boolean]
        def initialize(name, provision:, trust:)
          @name = name
          @provision = provision
          @trust = trust
          freeze
        end

        SKIP = new(:skip, provision: false, trust: false)
        PROVISION = new(:provision, provision: true, trust: false)
        TRUST = new(:trust, provision: true, trust: true)
        ALL = [SKIP, PROVISION, TRUST].freeze

        class << self
          # @param value [TlsMode, Symbol, String]
          # @return [TlsMode]
          # @raise [ArgumentError]
          def coerce(value)
            return value if value.is_a?(self)

            ALL.find { |mode| mode.name == value.to_sym } || raise(ArgumentError, "unknown TLS mode #{value.inspect}")
          end
        end

        # @return [Symbol]
        attr_reader :name

        # @return [Boolean]
        def provision?
          @provision
        end

        # @return [Boolean]
        def install_ca?
          @trust
        end
      end
    end
  end
end
