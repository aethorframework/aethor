# frozen_string_literal: true

require "erb"
require "json"
require "yaml"

require_relative "../../../extensions"
require_relative "../../gateway/wiring"
require_relative "../../networking/engine"
require_relative "../../networking/ingress_tcp"
require_relative "../../observability/engine"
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
        # Renders the platform graph into a merged Docker Compose document.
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
            Networking::Engine.provision_tls(graph, tls:) if tls.provision?
            merged = wire_ingress(merged, graph, context)
            merged = Observability::Engine.wire_compose(compose: merged, graph:)
            Credentials.wire_compose(compose: merged, credentials: context.view.credentials)
          end

          # @param merged [Hash]
          # @param graph [Graph::Graph]
          # @param context [ComposeContext] its workspace name is the namespace of the ingress
          # @return [Hash]
          def wire_ingress(merged, graph, context)
            namespace = context.view.workspace_name
            host = Networking::IngressHost.new(
              namespace:,
              docker_socket: DockerSocket.resolve,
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
            compose_modules = context.compose_modules
            merged = merge(compose_modules, context.view.workspace_name)
            LockImagePatcher.patch!(merged, compose_modules)
            WorkspaceApps::ComposeMerge.apply(merged, context)
            HostPorts.apply(merged)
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

        # Finds the socket of the active Docker context, which the ingress adapter mounts in place of
        # +/var/run/docker.sock+. On macOS with Docker Desktop the real socket is
        # ~/.docker/run/docker.sock, and /var/run/docker.sock is absent on the host.
        module DockerSocket
          module_function

          # @return [String, nil] nil when there is no Docker context to ask
          def resolve
            result = Support::ProcessRunner.capture("docker", "context", "inspect", "--format", "{{json .}}")
            docker_host(result.stdout) if result.success
          rescue StandardError
            nil
          end

          # @param json [String]
          # @return [String, nil]
          def docker_host(json)
            JSON.parse(json).dig("Endpoints", "docker", "Host")&.delete_prefix("unix://")
          end
        end

        # Replaces bare module image names in the merged compose with the locked image tags.
        module LockImagePatcher
          module_function

          # @param merged [Hash]
          # @param compose_modules [Array<Modules::Document>]
          # @return [Hash]
          def patch!(merged, compose_modules)
            lock = load_lock
            services = lock && services_hash(merged)
            compose_modules.each { |document| patch_service!(services, document, lock) } if services
            merged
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

          # @param services [Hash]
          # @param document [Modules::Document]
          # @param lock [Lock::Document]
          # @return [void]
          def patch_service!(services, document, lock)
            name = document.metadata.name
            entry = lock.modules[name]
            return unless entry&.image

            service = services[name.to_sym] || services[name]
            apply_image!(service, entry.image)
          end

          # @param service [Object]
          # @param image [String]
          # @return [void]
          def apply_image!(service, image)
            return unless service.is_a?(Hash)

            key = service.key?(:image) ? :image : "image"
            service[key] = image if service.key?(key)
          end
        end
      end
    end
  end
end
