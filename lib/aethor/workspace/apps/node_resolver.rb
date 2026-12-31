# frozen_string_literal: true

require_relative "app_resolver"
require_relative "../../pipeline/graph/builder"
require_relative "../../pipeline/modules/binder"
require_relative "../../pipeline/modules/registry"
require_relative "../../pipeline/rendering/compose_context"
require_relative "../../pipeline/rendering/workspace_apps/static_sites"

module Aethor
  module Workspace
    module Apps
      # Resolves the node a command that starts, stops, restarts or reads the logs of the stack names: a service of
      # workspace.yml (see {AppResolver}), a capability the stack runs, by its Compose service or by
      # what it provides (+database+), or the Compose service of a static site the stack serves
      # (+aethor_site_<name>+). A service of workspace.yml wins over a capability of the same name;
      # a capability that several modules provide (+tracing+) is ambiguous until one of them is named.
      class NodeResolver
        class << self
          # @param name [String, nil] the node, or nil to take the service of the checkout around +cwd+
          # @param cwd [String]
          # @return [Array(Symbol, String), Symbol] +[:ok, service]+, +:unknown+, +:outside+ or +:ambiguous+ (a
          #   directory in several checkouts), +:ambiguous_capability+ (a capability several modules provide)
          def resolve(name: nil, cwd: Dir.pwd)
            outcome = AppResolver.resolve(application: name, cwd:)
            outcome == :unknown ? capability(name.to_s.strip, modules) : outcome
          end

          # @return [Array<String>] the Compose services of the capabilities the stack runs and of the sites it serves
          def services = modules.keys + sites

          # @param capability [String] what a module provides (+tracing+)
          # @return [Array<String>] the Compose services that provide it
          def providers(capability) = providers_in(modules, capability)

          private

          # @param stack [Hash{String => Array<String>}] see {#modules}
          # @param capability [String]
          # @return [Array<String>]
          def providers_in(stack, capability) = stack.select { |_service, provides| provides.include?(capability) }.keys

          # @param name [String]
          # @param stack [Hash{String => Array<String>}] see {#modules}
          # @return [Array(Symbol, String), Symbol]
          def capability(name, stack)
            return [:ok, name] if stack.key?(name) || sites.include?(name)

            found = providers_in(stack, name)
            return :unknown if found.empty?

            found.one? ? [:ok, found.first] : :ambiguous_capability
          end

          # @return [Array<String>] the Compose services of the static sites the stack serves
          def sites = Pipeline::Rendering::WorkspaceApps::StaticSites.services

          # @return [Hash{String => Array<String>}] each Compose service of the stack and what its module provides
          def modules
            registry = Pipeline::Modules::Registry.load
            binding = Pipeline::Modules::Binder.bind(graph: Pipeline::Graph::Builder.build_defaults, registry:)
            Pipeline::Rendering::ComposeDocumentSelector
              .select(binding)
              .to_h { |document| [document.metadata.name, document.capabilities.provides] }
          end
        end
      end
    end
  end
end
