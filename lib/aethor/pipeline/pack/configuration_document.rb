# frozen_string_literal: true

require "forwardable"

require_relative "platform_document"
require_relative "configuration_document_builder"
require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # Immutable +local.yml+ document: runtime, network (domain/ingress/dns), policy and profiles.
      class ConfigurationDocument
        # Configuration metadata.name.
        Metadata = Data.define(:name)
        # API version and metadata identity.
        Identity = Data.define(:api_version, :metadata)
        # Document facets. Unset optional facets are +nil+.
        Facets = Data.define(:runtime, :network, :policy, :profiles)
        # Configuration policy: lifecycle, destroy expectation, optional domain pattern.
        Policy = Data.define(:lifecycle, :destroy, :domain_pattern)

        extend Forwardable

        attr_reader :identity, :facets

        # @!method api_version
        #   @return [String]
        # @!method metadata
        #   @return [Metadata]
        def_delegators :identity, :api_version, :metadata

        # @!method runtime
        #   @return [Pack::PlatformDocument::Runtime]
        # @!method network
        #   @return [Pack::PlatformDocument::Network, nil]
        # @!method policy
        #   @return [Policy, nil]
        # @!method profiles
        #   @return [Hash] profile catalog
        def_delegators :facets, :runtime, :network, :policy, :profiles

        # @param identity [Identity]
        # @param facets [Facets]
        def initialize(identity:, facets:)
          @identity = identity
          @facets = facets
          freeze
        end

        # @return [Symbol] {Schema::MODE_LOCAL}
        def mode = Schema::MODE_LOCAL

        # @return [Boolean]
        def local? = true

        # @param name [String]
        # @return [Boolean]
        def profile?(name)
          profiles.key?(name.to_s)
        end

        # @param name [String]
        # @return [Hash, nil]
        def profile(name)
          profiles[name.to_s]
        end

        class << self
          # @param raw [Hash]
          # @return [ConfigurationDocument]
          def build(raw)
            ConfigurationDocumentBuilder.build(raw)
          end
        end
      end
    end
  end
end
