# frozen_string_literal: true

require "erb"
require "yaml"

require_relative "../../../extensions"
require_relative "../../gateway/wiring"
require_relative "../../networking/engine"
require_relative "../../networking/ingress_hosts"
require_relative "../../networking/ingress_tcp"
require_relative "../../runtime/platform_stack/runtime_probe"
require_relative "../../observability/engine"
require_relative "../../lock/image_catalog"
require_relative "../../lock/parser"
require_relative "../../lock/schema"
require_relative "../../../workspace/repositories/repository_catalog"
require_relative "../../../support/process_runner"
require_relative "../compose_context"
require_relative "../compose_merger"
require_relative "../credentials"
require_relative "../host_ports"
require_relative "../workspace_apps/fragment_builder"
require_relative "../workspace_apps/apps_portal"
require_relative "../workspace_apps/static_sites"
require_relative "../renderer"
require_relative "../schema"
require_relative "../artifact"

module Aethor
  module Pipeline
    module Rendering
      module Renderers
        # Renders the platform graph into a merged Compose document.
        class ComposeRenderer < Rendering::Renderer
          class << self
            # @return [Symbol]
            def renderer_id
              Schema::RENDERER_DOCKER_COMPOSE
            end
          end

          # @return [Artifact]
          def render
            context = ComposeContext.build(module_binding, output:)
            merged = build_compose(context)
            body_yaml = YAML.dump(deep_stringify_keys(merged)).sub(/\A---\s*\n/, "")
            content = render_template(context, body_yaml)

            Artifact.new(renderer_id: self.class.renderer_id, path: context.output_path.to_s, content:)
          end

          private

          # @param context [ComposeContext]
          # @return [Hash]
          def build_compose(context)
            merged = ModuleComposer.call(context)
            Gateway::Wiring.write(merged, directory: File.dirname(context.output_path.to_s))
            wire_platform_facets(merged, context)
          end

          # @param merged [Hash]
          # @param context [ComposeContext]
          # @return [Hash]
          def wire_platform_facets(merged, context)
            graph = module_binding.graph
            provision_tls(merged, graph) if tls.provision?
            merged = wire_ingress(merged, graph, context)
            merged = Observability::Engine.wire_compose(compose: merged, graph:)
            Credentials.wire_compose(compose: merged, credentials: context.view.credentials)
          end

          # The certificate of the workspace, for the hosts its ingress will route (before the routes are wired).
          #
          # @param merged [Hash]
          # @param graph [Graph::Graph]
          # @return [void]
          def provision_tls(merged, graph)
            hosts = Networking::IngressHosts.of(merged, graph:, registry: module_binding.registry)
            Networking::Engine.provision_tls(graph, tls:, hosts:)
          end

          # @param merged [Hash]
          # @param graph [Graph::Graph]
          # @param context [ComposeContext] its workspace name is the namespace of the ingress
          # @return [Hash]
          def wire_ingress(merged, graph, context)
            namespace = context.view.workspace_name
            host = Networking::IngressHost.new(
              namespace:,
              socket: Aethor::Pipeline::Runtime::PlatformStack::RuntimeProbe.adapter.socket,
              networks: Aethor::Extensions.ingress_networks,
            )
            fitted = Networking::Engine.fit_ingress(compose: merged, graph:, host:)
            wired = Networking::Engine.wire_ingress(compose: fitted, graph:, registry: module_binding.registry)
            Networking::IngressTcp.new(kinds: Aethor::Extensions.ingress_tcp_kinds).apply(wired, graph)
          end

          # @param context [ComposeContext]
          # @param body_yaml [String]
          # @return [String]
          def render_template(context, body_yaml)
            template = ERB.new(File.read(Schema::COMPOSE_TEMPLATE), trim_mode: "-")
            template.result_with_hash(
              renderer_id: self.class.renderer_id,
              view: context.view,
              body_yaml: body_yaml,
            )
          end

          # @param hash [Hash]
          # @return [Hash]
          def deep_stringify_keys(hash)
            hash.each_with_object({}) do |(key, value), result|
              result[key.to_s] = value.is_a?(Hash) ? deep_stringify_keys(value) : value
            end
          end
        end

        # Merges module compose documents and applies lock and workspace-app overlays.
        module ModuleComposer
          module_function

          # @param context [ComposeContext]
          # @return [Hash]
          def call(context)
            merged = merged_document(context)
            WorkspaceApps::ComposeMerge.apply(merged, context)
            HostPorts.apply(merged)
          end

          # @param context [ComposeContext]
          # @return [Hash] the documents of the modules merged, with the images the lock pins
          def merged_document(context)
            compose_modules = context.compose_modules
            merged = merge(compose_modules, context.view.workspace_name)
            LockImagePatcher.patch!(merged, compose_modules, context.graph)
          end

          # @param compose_modules [Array<Modules::Document>]
          # @return [Hash]
          def merge(compose_modules, namespace)
            documents = ComposeDocumentLoader.load(compose_modules)
            ComposeMerger.merge(documents, namespace:)
          end
        end

        # Loads compose YAML documents from module manifests.
        module ComposeDocumentLoader
          module_function

          # @param modules [Array<Modules::Document>]
          # @return [Array<Hash>]
          def load(modules)
            modules.map do |document|
              YAML.safe_load_file(document.compose_path, permitted_classes: [], aliases: true) || {}
            end
          end
        end

        # Gives each module's service its image: the one +aethor.lock+ pins, else the one the lock would pin (the
        # module's image with the version the profile resolves, as {Lock::Generator} writes it), so a render before
        # the lock exists has the same tags.
        module LockImagePatcher
          module_function

          # @param merged [Hash]
          # @param compose_modules [Array<Modules::Document>]
          # @param graph [Graph::Graph]
          # @return [Hash]
          def patch!(merged, compose_modules, graph)
            services = services_hash(merged)
            return merged unless services

            patch_services!(services, compose_modules, graph)
            merged
          end

          # @param services [Hash]
          # @param compose_modules [Array<Modules::Document>]
          # @param graph [Graph::Graph]
          # @return [void]
          def patch_services!(services, compose_modules, graph)
            lock = load_lock
            compose_modules.each do |document|
              name = document.metadata.name
              apply_image!(services[name.to_sym] || services[name], image(document, lock, graph))
            end
          end

          # @return [Lock::Document, nil]
          def load_lock
            Lock::Parser.load
          rescue StandardError
            nil
          end

          # @param merged [Hash]
          # @return [Hash, nil]
          def services_hash(merged)
            services = merged[:services]
            services if services.is_a?(Hash)
          end

          # @param document [Modules::Document]
          # @param lock [Lock::Document, nil]
          # @param graph [Graph::Graph]
          # @return [String, nil]
          def image(document, lock, graph)
            metadata = document.metadata
            name = metadata.name
            locked = lock&.modules&.[](name)&.image
            locked || Lock::ImageCatalog.image_for(document, version: version(name, graph) || metadata.version)
          end

          # @param name [String] a module
          # @param graph [Graph::Graph]
          # @return [String, nil] the version the profile resolves for the capability the module provides
          def version(name, graph)
            graph
              .nodes_by_kind(:capability)
              .map(&:payload)
              .find { |payload| payload.modules.include?(name) }
              &.version
          end

          # @param service [Object]
          # @param image [String, nil]
          # @return [void]
          def apply_image!(service, image)
            return unless image && service.is_a?(Hash)

            key = service.key?(:image) ? :image : "image"
            service[key] = image if service.key?(key)
          end
        end
      end
    end
  end
end
