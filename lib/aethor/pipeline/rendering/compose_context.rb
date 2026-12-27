# frozen_string_literal: true

require "pathname"

require_relative "schema"
require_relative "../../adapters/registry"

module Aethor
  module Pipeline
    module Rendering
      # Context builder for Compose rendering.
      class ComposeContext
        # @param graph [Graph::Graph]
        # @param modules [Array<Modules::Document>]
        # @param output_path [Pathname]
        ComposeView = Data.define(
          :workspace_name,
          :platform_name,
          :profile_name,
          :modules,
          :network_domain,
          :credentials,
          :static_hosting,
        ) do
          # @param static_hosting [String] the static hosting adapter
          def initialize(static_hosting: Aethor::Adapters::Registry.ids(:static_hosting).first, **fields)
            super
          end
        end

        attr_reader :view, :compose_modules, :output_path

        # @return [Graph::Graph] the graph of the binding it renders
        def graph = @module_binding.graph

        class << self
          # @param module_binding [Modules::Binder::Binding]
          # @param output [String, Pathname, nil]
          # @return [ComposeContext]
          def build(module_binding, output: nil)
            new(module_binding, output:)
          end
        end

        # @param module_binding [Modules::Binder::Binding]
        # @param output [String, Pathname, nil]
        def initialize(module_binding, output: nil)
          @module_binding = module_binding
          @view = ComposeViewBuilder.build(module_binding)
          @compose_modules = ComposeDocumentSelector.select(module_binding)
          @output_path = OutputPathResolver.call(output)
        end
      end

      # Builds the compose template view from a module binding.
      module ComposeViewBuilder
        module_function

        # @param module_binding [Modules::Binder::Binding]
        # @return [ComposeContext::ComposeView]
        def build(module_binding)
          graph = module_binding.graph
          metadata = graph.metadata
          credentials = graph.node("credentials:platform")&.payload
          network = graph.node("network:platform")&.payload
          ComposeContext::ComposeView.new(
            workspace_name: metadata.workspace_name,
            platform_name: metadata.platform_name,
            profile_name: metadata.profile_name,
            modules: ComposeModuleNames.list(module_binding),
            network_domain: network&.domain,
            credentials: credentials,
            **{ static_hosting: network&.static_hosting }.compact,
          )
        end
      end

      # Lists module names from a binding graph.
      module ComposeModuleNames
        module_function

        # @param module_binding [Modules::Binder::Binding]
        # @return [Array<String>]
        def list(module_binding)
          module_binding.graph.nodes_by_kind(:module).map { |node| node.payload.name }
        end
      end

      # Selects module manifests that ship compose assets.
      module ComposeDocumentSelector
        module_function

        # @param module_binding [Modules::Binder::Binding]
        # @return [Array<Modules::Document>]
        def select(module_binding)
          ComposeModuleNames.list(module_binding).filter_map do |name|
            document = module_binding.registry.find(name)
            next unless document&.compose_path

            document
          end
        end
      end

      # Resolves compose artifact output paths.
      module OutputPathResolver
        module_function

        # @param output [String, Pathname, nil]
        # @return [Pathname]
        def call(output)
          return Pathname.new(output) if output

          Pathname.new(Schema.output_dir).join(Schema::DEFAULT_COMPOSE_FILENAME)
        end
      end
    end
  end
end
