# frozen_string_literal: true

require_relative "../networking/schema"
require_relative "../observability/selection"
require_relative "observability_edges"
require_relative "../resolution/dependency_registry"
require_relative "../resolution/schema"

module Aethor
  module Pipeline
    module Graph
      # Edge contribution strategies for {Builder}.
      module EdgeContributors
        module_function

        # @param assembly [Assembly]
        # @return [void]
        def capability_provides(assembly)
          assembly.resolved_capabilities.each do |capability|
            capability_node_id = Node.id_for(:capability, capability.id)
            provide_capability_modules(assembly, capability, capability_node_id)
          end
        end

        # @param assembly [Assembly]
        # @param capability [Object]
        # @param capability_node_id [String]
        # @return [void]
        def provide_capability_modules(assembly, capability, capability_node_id)
          capability.modules.each do |module_name|
            next unless assembly.module_active?(module_name)

            assembly.add_edge(
              from_id: Node.id_for(:module, module_name),
              to_id: capability_node_id,
              kind: :provides,
            )
          end
        end

        # @param assembly [Assembly]
        # @return [void]
        def tls_capability(assembly)
          return unless assembly.definition.tls

          assembly.add_edge(
            from_id: Node.id_for(:secret, "tls"),
            to_id: Node.id_for(:capability, :tls),
            kind: :provides,
          )
        end

        # @param assembly [Assembly]
        # @return [void]
        def module_dependencies(assembly)
          assembly.definition.modules.each do |module_name|
            depend_on_modules(assembly, module_name)
          end
        end

        # @param assembly [Assembly]
        # @param module_name [String]
        # @return [void]
        def depend_on_modules(assembly, module_name)
          Resolution::DependencyRegistry
            .dependencies_for(module_name, capabilities: assembly.definition.capabilities)
            .each do |dependency|
            assembly.add_edge(
              from_id: Node.id_for(:module, module_name),
              to_id: Node.id_for(:module, dependency),
              kind: :depends_on,
            )
          end
        end

        # @param assembly [Assembly]
        # @return [void]
        def service_exposes(assembly)
          assembly.definition.modules.each do |module_name|
            assembly.add_edge(
              from_id: Node.id_for(:service, module_name),
              to_id: Node.id_for(:module, module_name),
              kind: :exposes,
            )
          end
        end

        # @param assembly [Assembly]
        # @return [void]
        def resource_limits(assembly)
          assembly.definition.resources.each_key do |module_name|
            assembly.add_edge(
              from_id: Node.id_for(:module, module_name),
              to_id: Node.id_for(:resource, module_name),
              kind: :limits,
            )
          end
        end

        # @param assembly [Assembly]
        # @return [void]
        def network_routing(assembly)
          definition = assembly.definition
          ingress = definition.network&.ingress
          return unless ingress

          route_ingress(assembly, definition)
        end

        # @param assembly [Assembly]
        # @param definition [Object]
        # @return [void]
        def route_ingress(assembly, definition)
          module_name = Resolution::Schema::CAPABILITY_MODULE_MAP[:ingress]
          return unless definition.modules.include?(module_name)

          assembly.add_edge(
            from_id: Node.id_for(:network, "platform"),
            to_id: Node.id_for(:module, module_name),
            kind: :routes,
          )
        end

        # @param assembly [Assembly]
        # @return [void]
        def tls_secures(assembly)
          definition = assembly.definition
          network = definition.network
          return unless definition.tls
          return unless network&.ingress

          assembly.add_edge(
            from_id: Node.id_for(:secret, "tls"),
            to_id: Node.id_for(:module, network.ingress),
            kind: :secures,
          )
        end

        # @param assembly [Assembly]
        # @return [void]
        def service_discovery(assembly)
          definition = assembly.definition
          return unless definition.network

          discoverable_modules(definition).each do |module_name|
            assembly.add_edge(
              from_id: Node.id_for(:network, "platform"),
              to_id: Node.id_for(:service, module_name),
              kind: :discovers,
            )
          end
        end

        # @param definition [Object]
        # @return [Array<String>]
        def discoverable_modules(definition)
          definition.modules.reject do |module_name|
            Networking::Schema.ingress_module?(module_name) || !Networking::Schema::DEFAULT_PORTS.key?(module_name)
          end
        end

        # @param assembly [Assembly]
        # @return [void]
        def runtime_hosting(assembly)
          runtime_id = Node.id_for(:runtime, "platform")
          assembly.definition.modules.each do |module_name|
            assembly.add_edge(
              from_id: runtime_id,
              to_id: Node.id_for(:module, module_name),
              kind: :hosts,
            )
          end
        end

        # @param assembly [Assembly]
        # @return [void]
        def observability_pipeline(assembly)
          ObservabilityEdges.new(assembly:, selection: Observability::Selection.for(assembly.definition.modules)).add
        end

        PIPELINE = [
          method(:capability_provides),
          method(:tls_capability),
          method(:module_dependencies),
          method(:service_exposes),
          method(:resource_limits),
          method(:network_routing),
          method(:service_discovery),
          method(:tls_secures),
          method(:observability_pipeline),
          method(:runtime_hosting),
        ].freeze
      end
    end
  end
end
