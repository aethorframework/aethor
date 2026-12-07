# frozen_string_literal: true

require_relative "resource_limits"
require_relative "schema"

module Aethor
  module Pipeline
    module Resolution
      # Canonical output of the capability resolution pipeline.
      class ResolvedDefinition
        # Resolved profile identifiers.
        Metadata = Data.define(:workspace_name, :platform_name, :profile_name)
        # Workspace capability bound to a platform module.
        ResolvedCapability = Data.define(:id, :required, :version, :modules, :status)
        # Workspace, platform, and environment snapshots carried through graph assembly.
        Payload = Data.define(
          :repositories,
          :toolchain,
          :runtime,
          :network,
          :tls,
          :credentials,
          :capabilities,
          :modules,
          :activation,
          :resources,
        )

        attr_reader :metadata, :payload

        # @param metadata [Metadata]
        # @param payload [Payload]
        def initialize(metadata:, payload:)
          @metadata = metadata
          @payload = payload
          freeze
        end

        # @return [Array<Pack::Workspace::Document::Repository>]
        def repositories = payload.repositories

        # @return [Pack::Workspace::Document::Toolchain, nil]
        def toolchain = payload.toolchain

        # @return [Pack::PlatformDocument::Runtime]
        def runtime = payload.runtime

        # @return [Pack::PlatformDocument::Network, nil]
        def network = payload.network

        # @return [Pack::PlatformDocument::Tls, nil]
        def tls = payload.tls

        # @return [Pack::PlatformDocument::Credentials]
        def credentials = payload.credentials

        # @return [Array<ResolvedCapability>]
        def capabilities = payload.capabilities

        # @return [Array<String>]
        def modules = payload.modules

        # @return [Capabilities]
        def activation = payload.activation

        # @return [Hash{Symbol => ResourceLimits}]
        def resources = payload.resources

        # @param id [Symbol, String]
        # @return [ResolvedCapability, nil]
        def capability(id)
          capabilities.find { |entry| entry.id == id.to_sym }
        end

        # @param id [Symbol, String]
        # @param facet [Symbol, String, nil]
        # @return [Boolean]
        def capability_enabled?(id, facet = nil)
          activation.enabled?(id, facet)
        end

        class << self
          # @param metadata [Metadata]
          # @param fields [Hash] {Payload} members; required: +:repositories+ (Array<Pack::Workspace::Document::Repository>),
          #   +:runtime+, +:credentials+, +:capabilities+ (Array<ResolvedCapability>), +:modules+ (Array<String>),
          #   +:activation+ (Capabilities), +:resources+ (Hash{Symbol => ResourceLimits});
          #   optional (default +nil+): +:toolchain+, +:network+, +:tls+
          # @return [ResolvedDefinition]
          def compose(metadata:, **fields)
            attrs = { toolchain: nil, network: nil, tls: nil }.merge(fields)
            new(
              metadata: metadata,
              payload: Payload.new(
                **attrs,
                repositories: attrs.fetch(:repositories).freeze,
                capabilities: attrs.fetch(:capabilities).freeze,
                modules: attrs.fetch(:modules).freeze,
                resources: attrs.fetch(:resources).freeze,
              ),
            )
          end
        end
      end
    end
  end
end
