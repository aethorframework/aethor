# frozen_string_literal: true

require_relative "../modules/bindings/module_adapter"
require_relative "platform_document"
require_relative "../resolution/active_modules"
require_relative "../resolution/module_orderer"
require_relative "../resolution/resolved_definition"
require_relative "../resolution/schema"
require_relative "../resolution/tls_facet"
require_relative "activation_tree"
require_relative "local_credentials"
require_relative "resolver"

module Aethor
  module Pipeline
    module Pack
      # Adapts a {Resolved} pack profile into a {Resolution::ResolvedDefinition}.
      #
      # Pack profile presence = capability ON (no separate enabled tree). Local
      # credentials default from env / well-known local defaults.
      class DefinitionAdapter
        PLATFORM_NAME = "pack"
        OBSERVABILITY_MODULE_FACETS = %i[metrics dashboards].freeze

        class << self
          # @param resolved [Resolved]
          # @return [Resolution::ResolvedDefinition]
          def to_definition(resolved)
            new(resolved).to_definition
          end

          # @return [Pack::PlatformDocument::Credentials]
          def local_credentials
            LocalCredentials.call
          end
        end

        # @param resolved [Resolved]
        def initialize(resolved)
          @resolved = resolved
          @index = resolved.capabilities.group_by(&:id)
        end

        # @return [Resolution::ResolvedDefinition]
        def to_definition
          capabilities = Resolution::Schema::CAPABILITIES.map { |id| build_entry(id) }
          Resolution::ResolvedDefinition.compose(
            metadata: metadata,
            repositories: resolved.repositories,
            runtime: resolved.runtime,
            network: network,
            tls: Resolution::TlsFacet.from(capabilities),
            credentials: self.class.local_credentials,
            capabilities: capabilities,
            modules: Resolution::ModuleOrderer.order(Resolution::ActiveModules.collect(capabilities), capabilities:),
            activation: activation,
            resources: resources,
          )
        end

        private

        attr_reader :resolved, :index

        def metadata
          Resolution::ResolvedDefinition::Metadata.new(
            workspace_name: resolved.workspace_name,
            platform_name: PLATFORM_NAME,
            profile_name: resolved.profile_name,
          )
        end

        def activation
          ActivationTree.new(resolved.capabilities).build
        end

        def resources
          resolved.capabilities.filter_map(&:resource_entry).to_h
        end

        def network
          resolved.network&.with_domain("#{resolved.workspace_name}.localhost")
        end

        def build_entry(capability_id)
          modules = modules_for(capability_id)
          status = modules.empty? ? Resolution::Schema::STATUS_OPTIONAL_ABSENT : Resolution::Schema::STATUS_RESOLVED
          Resolution::ResolvedDefinition::ResolvedCapability.new(
            id: capability_id,
            required: false,
            version: first_version(capability_id, modules),
            modules: modules,
            status: status,
          )
        end

        def modules_for(capability_id)
          case capability_id
          when :observability then module_names_for(:observability, OBSERVABILITY_MODULE_FACETS)
          when :tracing then module_names_for(:observability, %i[tracing])
          else module_names_for(capability_id, [nil])
          end
        end

        def module_names_for(capability_id, facets)
          Array(index[capability_id]).filter_map do |capability|
            next unless facets.include?(capability.facet)

            capability.module_name
          end
        end

        def first_version(capability_id, modules)
          return if modules.empty?

          Array(index[capability_id == :tracing ? :observability : capability_id])
            .find { |capability| capability.module_name == modules.first }
            &.version
        end
      end
    end
  end
end
