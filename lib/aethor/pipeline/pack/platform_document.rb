# frozen_string_literal: true

module Aethor
  module Pipeline
    module Pack
      # Immutable representation of a validated platform definition.
      class PlatformDocument
        # Platform metadata fields.
        Metadata = Data.define(:name)
        # Container runtime selection for this platform profile.
        Runtime = Data.define(:implementation)
        # Networking strategy for local service discovery and ingress.
        Network = Data.define(:domain, :ingress, :dns) do
          # @param new_domain [String]
          # @return [Network]
          def with_domain(new_domain)
            self.class.new(domain: new_domain, ingress:, dns:)
          end
        end
        # TLS provisioner selector derived from the bound tls module.
        Tls = Data.define(:implementation)
        # Shared local admin credentials for compose services and DATABASE_URL.
        Credentials = Data.define(:user, :password)
        # 1:1 capability binding: one catalog module per leaf.
        CapabilityBinding = Data.define(:module_name, :version)
        # Observability facet bindings.
        Observability = Data.define(:metrics, :dashboards, :tracing)
        # Document identity.
        Identity = Data.define(:api_version, :metadata)
        # Runtime, networking, and shared credentials.
        Infrastructure = Data.define(:runtime, :network, :credentials)
        # Capability bindings (catalog module per leaf).
        Bindings = Data.define(:capabilities)

        attr_reader :identity, :infrastructure, :bindings

        # @param identity [Identity]
        # @param infrastructure [Infrastructure]
        # @param bindings [Bindings]
        def initialize(identity:, infrastructure:, bindings:)
          @identity = identity
          @infrastructure = infrastructure
          @bindings = bindings
          freeze
        end

        # @return [String]
        def api_version = identity.api_version

        # @return [Metadata]
        def metadata = identity.metadata

        # @return [Runtime]
        def runtime = infrastructure.runtime

        # @return [Network, nil]
        def network = infrastructure.network

        # @return [Credentials]
        def credentials = infrastructure.credentials

        # @return [Hash{Symbol => CapabilityBinding, Observability}]
        def capabilities = bindings.capabilities

        # @param id [Symbol, String]
        # @return [CapabilityBinding, Observability, nil]
        def capability(id)
          capabilities[id.to_sym]
        end
      end
    end
  end
end
