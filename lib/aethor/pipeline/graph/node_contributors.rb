# frozen_string_literal: true

require_relative "../resolution/schema"
require_relative "graph"
require_relative "service_endpoints"

module Aethor
  module Pipeline
    module Graph
      # Node contribution strategies for {Builder}.
      module NodeContributors
        module_function

        # @param assembly [Assembly]
        # @return [void]
        def runtime(assembly)
          definition = assembly.definition
          assembly.add_node(
            Node.id_for(:runtime, "platform"),
            :runtime,
            Graph::RuntimePayload.new(implementation: definition.runtime.implementation),
          )
        end

        # @param assembly [Assembly]
        # @return [void]
        def network(assembly)
          network = assembly.definition.network
          return unless network

          assembly.add_node(
            Node.id_for(:network, "platform"),
            :network,
            Graph::NetworkPayload.new(domain: network.domain, ingress: network.ingress, dns: network.dns),
          )
        end

        # @param assembly [Assembly]
        # @return [void]
        def tls_secret(assembly)
          tls = assembly.definition.tls
          return unless tls

          assembly.add_node(
            Node.id_for(:secret, "tls"),
            :secret,
            Graph::SecretPayload.new(name: "tls", implementation: tls.implementation),
          )
        end

        # @param assembly [Assembly]
        # @return [void]
        def credentials(assembly)
          credentials = assembly.definition.credentials
          assembly.add_node(
            Node.id_for(:credentials, "platform"),
            :credentials,
            Graph::CredentialsPayload.new(user: credentials.user, password: credentials.password),
          )
        end

        # @param assembly [Assembly]
        # @return [void]
        def capabilities(assembly)
          assembly.resolved_capabilities.sort_by(&:id).each do |capability|
            add_capability_node(assembly, capability)
          end
        end

        # @param assembly [Assembly]
        # @param capability [Object]
        # @return [void]
        def add_capability_node(assembly, capability)
          capability_id = capability.id
          assembly.add_node(
            Node.id_for(:capability, capability_id),
            :capability,
            Graph::CapabilityPayload.new(
              capability_id: capability_id,
              version: capability.version,
              required: capability.required,
              status: capability.status,
              modules: capability.modules,
            ),
          )
        end

        # @param assembly [Assembly]
        # @return [void]
        def modules(assembly)
          definition = assembly.definition
          definition.modules.each do |module_name|
            assembly.add_node(
              Node.id_for(:module, module_name),
              :module,
              Graph::ModulePayload.new(name: module_name),
            )
            assembly.add_node(
              Node.id_for(:service, module_name),
              :service,
              Graph::ServicePayload.new(
                module_name: module_name,
                host: ServiceEndpoints.host(definition, module_name),
                port: ServiceEndpoints.port(module_name),
                scheme: ServiceEndpoints.scheme(definition),
              ),
            )
          end
        end

        # @param assembly [Assembly]
        # @return [void]
        def resources(assembly)
          resource_entries(assembly.definition).each do |name, limits|
            add_resource_node(assembly, name, limits)
          end
        end

        # @param definition [Object]
        # @return [Array<Array>]
        def resource_entries(definition)
          definition.resources.map { |module_name, limits| [module_name.to_s, limits] }.sort_by(&:first)
        end

        # @param assembly [Assembly]
        # @param name [String]
        # @param limits [Object]
        # @return [void]
        def add_resource_node(assembly, name, limits)
          assembly.add_node(
            Node.id_for(:resource, name),
            :resource,
            Graph::ResourcePayload.new(module_name: name, memory: limits.memory, cpu: limits.cpu),
          )
        end

        PIPELINE = [
          method(:runtime),
          method(:network),
          method(:tls_secret),
          method(:credentials),
          method(:capabilities),
          method(:modules),
          method(:resources),
        ].freeze
      end
    end
  end
end
